---
name: skill-manager-wo2
description: Handoff instructions for Work Order 2 — Core Skill Operations
---

# WO2: Core Skill Operations

## Role Definition

You are an expert senior software engineer and execution-focused worker agent. You are NOT the Principal Architect. Do not make high-level architectural decisions, do not branch, and do not plan. Your task is strictly limited to executing the checklist below.

## Objective

Implement the five core operations that move skills between the global registry and project workspaces: `add`, `install`, `push`, `pull`, and `status`.

## Context

Read the full design document for architectural context: `docs/design.md` (sections 3, 4.3–4.7 are most relevant).

**Prerequisite:** WO1 must be complete. The `scripts/lib/common.sh` and `scripts/init.sh` must exist and work.

## Strict Boundary Box

- **DO** create: `scripts/add.sh`, `scripts/install.sh`, `scripts/push.sh`, `scripts/pull.sh`, `scripts/status.sh`
- **DO** create/manage project-side `workspace.json` in `.agents/skills/skill-manager-workspace/`
- **DO** update `registry/registry.json` when adding skills, including fork detection
- **DO NOT** implement remote cache operations (refresh, search) — that is WO3
- **DO NOT** implement trust tier enforcement — that is Phase 2
- **DO NOT** create the SKILL.md — that is WO4
- **DO** reuse `lib/common.sh` for JSON handling, config loading, and error formatting

## Line-Item Instructions

### 1. Create `scripts/add.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.3
- [ ] **Mode 1 (named):** Required fields: `name` and `project` path. Optional: `source`
- [ ] **Mode 2 (URL):** Required fields: `url` and `project` path. Uses `parse_github_url()` from common.sh
- [ ] Logic:
  1. If `url` provided, parse into repo/branch/path. Check if repo already in cache — widen sparse cone or clone fresh
  2. If `name` provided, look in `~/.gemini/skill-library/registry/` first, then `~/.gemini/skill-library/cache/<source>/`
  3. If found in cache but not registry, copy into registry and update `registry.json`
  4. Copy skill directory into project's `.agents/skills/<name>/`
  5. Update `workspace.json` with full provenance (repo, branch, path, pinned hash)
  6. Create `.agents/skills/skill-manager-workspace/` directory if it doesn't exist
- [ ] Return JSON response per contract
- [ ] Handle collision: if skill already exists in project, return error unless `{"force": true}`

### 2. Create `scripts/install.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.4
- [ ] Required field: `project` path
- [ ] Logic:
  1. Read `workspace.json` from `.agents/skills/skill-manager-workspace/`
  2. For each skill, check if it exists in registry
  3. If missing from registry, use `origin` URL in workspace.json to fetch via sparse checkout
  4. Copy from registry → project's `.agents/skills/<name>/`
  5. Use `rsync` or `cp -R` with appropriate handling
  6. Report per-skill status (installed, up-to-date, missing, fetched from origin)
- [ ] Create `workspace.json` if it doesn't exist (with empty skills map)
- [ ] Return JSON response per contract

### 3. Create `scripts/push.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.5
- [ ] Required field: `project` path
- [ ] Optional: `skills` array (defaults to all skills in project), `remote` boolean
- [ ] Logic:
  1. For each skill, diff project copy vs registry copy
  2. Copy changed files from project → registry
  3. **Fork detection:** If skill type is `imported` and files have changed, flip to `forked` in both `registry.json` and `workspace.json`, recording the fork-point hash
  4. `git -C <registry> add .` and `git -C <registry> commit -m "Update <skill> from <project>"`
  5. If `remote: true`, run `git -C <registry> push`
- [ ] Return JSON response with changed files count, commit hash, and any fork transitions

### 4. Create `scripts/pull.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.6
- [ ] Required field: `project` path
- [ ] Optional: `skills` array (defaults to all)
- [ ] Logic: copy from registry → project for each skill
- [ ] Return JSON response per contract

### 5. Create `scripts/status.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.7
- [ ] Required field: `project` path
- [ ] Logic:
  1. Read `workspace.json` and compare with registry state
  2. For each skill, compare file checksums between project and registry copies
  3. Read `registry.json` for type (authored/imported/forked) and origin metadata
  4. Determine sync status: `up-to-date`, `modified-locally`, `registry-ahead`, `diverged`
- [ ] Return JSON response with per-skill status

## Status Update (2026-05-15)

- [x] **Execution Complete**: All core operations (`add`, `install`, `push`, `pull`, `status`) implemented and verified.
- [x] **Fork Detection**: Verified transition from `imported` to `forked`.
- [x] **Integration Test**: Passed via `test_wo2.sh`.
- [x] **Distilled**: State packaged for next work order.

**Handoff**: WO2 is finalized. WO3 (Remote Cache & Search) is the next logical step.

### 6. Integration Test

- [ ] Create a test script or run manually:
  1. Run `init.sh` to bootstrap registry
  2. Manually copy a test skill (e.g., the existing `distillery/` skill) into the registry
  3. Update `registry.json` to track it as an authored skill
  4. Create a test project directory with an empty `.agents/` dir
  5. Run `add.sh` to add the skill to the test project
  6. Verify the skill appears in project's `.agents/skills/` and `skills.json`
  7. Modify a file in the project's copy
  8. Run `push.sh` — verify registry is updated and git commit is created
  9. Run `status.sh` — verify it reports `up-to-date`
  10. Modify the registry copy directly
  11. Run `status.sh` — verify it reports `registry-ahead`
  12. Run `pull.sh` — verify project is updated

## Verification Requirement

Before distilling or committing, you MUST ask the user if they are happy with the implementation. Only after approval should you invoke the `@distillery` skill to package the state and drop control.
