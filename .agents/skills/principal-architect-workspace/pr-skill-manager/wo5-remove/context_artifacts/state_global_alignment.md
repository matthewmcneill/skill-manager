# State: Global Environment Alignment

## Path Standards
The `skill-manager` is now aligned with the Antigravity environment defaults:
- **Global Skills**: `~/.gemini/antigravity/skills/` (Migrated from `custom-skills/`).
- **Global Rules**: `~/.gemini/antigravity/rules/` (New directory for behavioral enforcements).
- **Global Registry**: `~/.gemini/skill-library/` (Remains the source of truth for all remotes).

## Core Rules
- **Workspace Enforcer**: Now exists as a global rule (`~/.../rules/workspace-enforcer.md`). It mandates that agents check `.agents/rules/` in every workspace before starting work.

## Remote Registry
Total registered remotes: 11
- Includes: `skill-manager` (Tier 1), `agent-skills` (Tier 1), `anthropic` (Tier 2), `planetscale` (Tier 2), `firebase` (Tier 2), `homeassistant` (Tier 3), `network-skills` (Tier 3).
