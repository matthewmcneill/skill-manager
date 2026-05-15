# State: Core Operations Implementation

## Implemented Scripts

All scripts are located in `.agents/skills/skill-manager/scripts/` and use `lib/common.sh` for shared logic.

### 1. `add.sh`
- Supports `name` mode (registry lookup) and `url` mode (GitHub URL parsing).
- Automatically widen sparse checkout cones for remote repositories.
- Updates `registry.json` (global) and `workspace.json` (local).

### 2. `install.sh`
- Materializes all skills listed in `workspace.json`.
- Can fetch missing skills from origin URLs directly into the registry on a fresh machine.

### 3. `push.sh`
- Syncs project changes back to the registry.
- **Fork Detection**: Checks if the skill `type` is `imported`. If changes are found, it flips the type to `forked` and records `forkedFromHash`.
- Commits changes to the registry git repository.

### 4. `pull.sh`
- Synchronizes registry updates into the project workspace.

### 5. `status.sh`
- Compares project and registry copies using `diff`.
- Reports sync status and origin metadata for all skills in the project.

## Provenance Model
The `workspace.json` file (in `.agents/skills/skill-manager-workspace/`) is the source of truth for project-local skill state and origin tracking. It is designed to be committed to the project repo.
