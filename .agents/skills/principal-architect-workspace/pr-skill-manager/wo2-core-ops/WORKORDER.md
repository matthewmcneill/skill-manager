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

Read the full design document for architectural context: `docs/design.md` (sections 3, 4.3–4.7, and 6 are most relevant).

**Prerequisite:** WO1 must be complete. The `scripts/lib/common.sh` and `scripts/init.sh` must exist and work.

## Strict Boundary Box

- **DO** create: `scripts/add.sh`, `scripts/install.sh`, `scripts/push.sh`, `scripts/pull.sh`, `scripts/status.sh`
- **DO** create/manage project-side `.agents/skills.json` files
- **DO** update `registry/registry.json` when adding authored skills
- **DO NOT** implement remote cache operations (refresh, search) — that is WO3
- **DO NOT** implement trust tier enforcement — that is Phase 2
- **DO NOT** create the SKILL.md — that is WO4
- **DO** reuse `lib/common.sh` for JSON handling, config loading, and error formatting

## Line-Item Instructions

### 1. Create `scripts/add.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.3
- [ ] Required fields: `name` and `project` path
- [ ] Optional field: `source` (defaults to registry lookup)
- [ ] Logic:
  1. Look for the skill in `~/.gemini/skill-library/registry/` first
  2. If not found and `source` is specified, look in `~/.gemini/skill-library/cache/<source>/`
  3. If found in cache but not registry, copy into registry and update `registry.json`
  4. Copy skill directory into project's `.agents/skills/<name>/`
  5. Update project's `.agents/skills.json` (create if it doesn't exist)
- [ ] Return JSON response per contract
- [ ] Handle collision: if skill already exists in project, return error unless `{"force": true}`

### 2. Create `scripts/install.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.4
- [ ] Required field: `project` path
- [ ] Logic:
  1. Read project's `.agents/skills.json`
  2. For each skill listed, check if it exists in registry
  3. Copy from registry → project's `.agents/skills/<name>/`
  4. Use `rsync` or `cp -R` with appropriate handling
  5. Report per-skill status (installed, up-to-date, missing)
- [ ] Create `.agents/skills.json` if it doesn't exist (with empty skills array)
- [ ] Return JSON response per contract

### 3. Create `scripts/push.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.5
- [ ] Required field: `project` path
- [ ] Optional: `skills` array (defaults to all skills in project), `remote` boolean
- [ ] Logic:
  1. For each skill, diff project copy vs registry copy
  2. Copy changed files from project → registry
  3. `git -C <registry> add .` and `git -C <registry> commit -m "Update <skill> from <project>"`
  4. If `remote: true`, run `git -C <registry> push`
- [ ] Return JSON response with changed files count and commit hash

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
  1. Read project's `skills.json`
  2. For each skill, compare file checksums between project and registry copies
  3. Read `registry.json` for type (authored/imported) and origin metadata
  4. Determine sync status: `up-to-date`, `modified-locally`, `registry-ahead`, `diverged`
- [ ] Return JSON response with per-skill status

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
