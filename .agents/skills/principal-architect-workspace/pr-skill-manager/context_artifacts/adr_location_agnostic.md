# ADR: Location-Agnostic Skill Installation

## Decision
SKILL.md uses `<SKILL_DIR>` placeholder in all script examples instead of hardcoded paths. Agent resolves from the SKILL.md file's own location.

## Context
Antigravity supports two skill locations:
- **Global**: `~/.gemini/antigravity/skills/` — available in all sessions
- **Repo-local**: `<workspace>/.agents/skills/` — committed with the repo

The skill-manager is a meta-tool that manages other skills. It should work from either location.

## Analysis
All scripts use `SCRIPT_DIR="${0:A:h}"` to find `lib/common.sh` relative to themselves. They take `project` as an explicit JSON argument. The global library is always at `~/.gemini/skill-library/` regardless. **Nothing in the scripts is location-dependent.**

The problem was SKILL.md: examples hardcoded `.agents/skills/skill-manager/scripts/init.sh`. A global install would break these.

## Resolution
- SKILL.md preamble explains both locations
- All examples use `<SKILL_DIR>/scripts/<command>.sh`
- Agent derives `SKILL_DIR` from the SKILL.md file it loaded
- `"project": "global"` routes to `~/.gemini/antigravity/custom-skills/` for platform-wide installs
