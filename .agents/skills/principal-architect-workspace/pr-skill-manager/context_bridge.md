---
title: "Skill Manager — Full Build Distillation (WO1–WO5)"
distilled_at: "2026-05-15T23:52:00Z"
original_plan_id: "pr-skill-manager"
artifacts:
  - context_artifacts/adr_architecture.md
  - context_artifacts/adr_location_agnostic.md
  - context_artifacts/adr_qa_audit.md
  - context_artifacts/graveyard_eval_merge_conflicts.md
  - context_artifacts/state_final_manifest.md
---

## Executive Summary

The Skill Manager — a self-dogfooding "Skill-as-Toolbox" system — has been fully designed, implemented across 5 work orders (WO1–WO5), QA-audited, and pushed to `main` at `https://github.com/matthewmcneill/skill-manager`. It provides 11 shell scripts with JSON I/O contracts for managing, versioning, and syncing AI skills across projects and globally.

## What Was Built

| WO | Scope | Key Deliverables |
|---|---|---|
| WO1 | Foundation | `init.sh`, `lib/common.sh`, `config.json`, `registry.json` schemas |
| WO2 | Core Ops | `add.sh`, `install.sh`, `push.sh`, `pull.sh`, `status.sh` — fork detection |
| WO3 | Remote Cache | `add-remote.sh`, `refresh.sh`, `search.sh` — sparse checkout, frontmatter parsing |
| WO4 | Integration | `SKILL.md`, `references/`, self-bootstrapping test |
| WO5 | Remove | `remove.sh` — with purge option for registry cleanup |

## Key Architectural Decisions Made During This Session

1. **Workspace.json → skills.json**: Renamed for clarity; now at `.agents/skills.json`
2. **Location-agnostic**: SKILL.md uses `<SKILL_DIR>` convention — works from `~/.gemini/antigravity/skills/` (global) or `.agents/skills/` (repo-local)
3. **Global install**: `"project": "global"` routes to `~/.gemini/antigravity/custom-skills/`
4. **Recursive discovery**: Any directory containing a `SKILL.md` is a skill, regardless of nesting
5. **skillsPath defaults to `.`**: Searches entire remote repo root, not just `skills/`
6. **`.gitignore` for skills**: `.agents/skills/*` excluded with `!skill-manager/` exception — prevents duplicate indexing when repo is used as a remote library
7. **Description triggering**: Expanded with "pushy" trigger phrases per skill-creator guidelines, including remove/uninstall/delete/prune keywords

## Next Steps

- **Phase 2**: Implement `update.sh` with trust tier enforcement (spec in `references/trust-tiers.md`)
- **Phase 3**: Optional MCP server wrapper for the JSON I/O scripts
- **Live testing**: Use the skill-manager to manage skills across real projects and iterate on edge cases

> [!WARNING]
> Do NOT read the detailed artifacts below unless your current task explicitly requires the deep context. If needed, use your read tool on `context_artifacts/[filename]`.

- `context_artifacts/adr_architecture.md` — Three-tier skill model, sparse checkout cache, fork detection design
- `context_artifacts/adr_location_agnostic.md` — Why SKILL.md uses `<SKILL_DIR>` and how global vs local resolution works
- `context_artifacts/adr_qa_audit.md` — Full quality audit findings and how each P0/P1/P2 was resolved
- `context_artifacts/graveyard_eval_merge_conflicts.md` — Merge conflict patterns when PA + worker branches touch SKILL.md
- `context_artifacts/state_final_manifest.md` — Complete file tree and script inventory
