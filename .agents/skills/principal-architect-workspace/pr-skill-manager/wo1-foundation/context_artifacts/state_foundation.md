# State: Directory Structure & Foundation

## Foundational Scaffolding
The foundation for the Skill Manager is implemented in `.agents/skills/skill-manager/`.

### Core Components
1. **`scripts/lib/common.sh`**:
   - `json_response()`, `json_error()`
   - `resolve_skill_manager_home()`: Respects `SKILL_MANAGER_HOME` or defaults to `~/.gemini/skill-library`.
   - `parse_github_url()`: Decomposes deep GitHub links.
   - `parse_frontmatter()`: YAML frontmatter extractor for `SKILL.md`.

2. **`scripts/init.sh`**:
   - Creates `~/.gemini/skill-library/`.
   - Initializes `registry/` as a Git repo.
   - Generates `registry/registry.json` and `config.json`.
   - Idempotent with `--force` override.

### Global Registry Schema
- `registry/registry.json`: `{"version": 1, "skills": {}}`
- `config.json`: `{"version": 1, "remotes": []}`

## Status
Foundation is verified and ready for WO2 (Core Skill Operations).
