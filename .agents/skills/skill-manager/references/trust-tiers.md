# Trust Tiers Specification

The `skill-manager` uses a three-tier trust system to manage updates from remote skill repositories. These tiers determine the level of human intervention required before a skill is updated in the local registry.

## Tier 1: Automated Updates
**Description:** High-trust repositories.
- **Example:** Your own authored skills repo, your company's official library, or a trusted partner's repo.
- **Behaviour:** Updates are automatically applied to the registry during a `refresh` or `update` operation.
- **Project Impact:** If a project uses an `imported` skill from a Tier 1 remote, it can be updated to the latest version without intervention.

## Tier 2: Notification & Manual Trigger
**Description:** Semi-trusted community repositories.
- **Example:** A popular community-maintained library with a good track record but not officially vetted by your team.
- **Behaviour:** The system detects updates and notifies the user (e.g., via `status` or a dedicated notification in the UI). 
- **User Action:** A manual command (e.g., `update --skill <name>`) is required to pull the update into the local registry.
- **Project Impact:** Changes are staged in the registry but not pushed to projects until the user triggers the update.

## Tier 3: Review & Explicit Approval
**Description:** Untrusted or experimental repositories.
- **Example:** A new, unverified GitHub repository or an experimental branch of a public library.
- **Behaviour:** Any update mandates a full review.
- **User Action:** The system generates a Git diff between the current local version and the upstream version. The user must review the diff and provide explicit approval (e.g., `update --approve --skill <name>`) to apply the change.
- **Project Impact:** Maximum security. No changes can enter the registry without a human "eyes-on" check.

---

## Technical Implementation (Phase 2)

While trust tiers are defined in `config.json` and `registry.json`, the enforcement logic is implemented in `update.sh`.

### Phase 2 Enforcement Behavior
- **Tier 1:** `update.sh` will automatically fetch, merge, and commit changes to the registry.
- **Tier 2:** `update.sh` will fetch the changes to a temporary branch and prompt the user to run `update --apply` to merge.
- **Tier 3:** `update.sh` will fetch changes and present a diff. It will block any merge until `update --approve` is called.

### Tier Assignment Flow
The trust tier of a skill flows through the following path:
1. **`config.json`**: When a remote is added via `add-remote.sh`, its default `trustTier` is stored here.
2. **`registry.json`**: When a skill is first added via `add.sh`, it inherits the `trustTier` from its source remote (recorded in the `origin` object).
3. **`workspace.json`**: When a skill is installed into a project, its current `trustTier` and `type` are mirrored here to ensure the project-local agent knows the update constraints.

### Transition to 'Forked'
If a user modifies an `imported` skill locally, the system automatically transitions the skill type to `forked`. Trust tiers no longer apply to auto-updates for forked skills; instead, the system will only show the diff between the local fork and the upstream, allowing for manual merging.
