# ADR: Remove & Purge Logic Implementation

## Context
Work Order 5 required a mechanism to uninstall skills from projects and optionally purge them from the global registry.

## Decision
1. **Zsh + JQ**: Used for manifest updates (`skills.json` and `registry.json`) to ensure data integrity.
2. **Git Integration**: Registry purges automatically trigger a `git commit` in the registry directory to maintain version history.
3. **Safety Shield**: Implemented a hard-coded check that prevents the removal of the `skill-manager` itself unless the `force` flag is explicitly set.
4. **Clean Exit**: Registry stdout is suppressed to ensure the script's final output remains a valid JSON contract.

## Rationale
- Using Git for the registry ensures that "purging" a skill is a reversible operation (via git revert).
- The safety shield prevents a "sawing off the branch you're sitting on" scenario where an agent accidentally uninstalls its own management tools.
