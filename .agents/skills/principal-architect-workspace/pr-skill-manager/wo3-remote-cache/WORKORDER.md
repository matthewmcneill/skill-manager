---
name: skill-manager-wo3
description: Handoff instructions for Work Order 3 — Remote Cache & Search
---

# WO3: Remote Cache & Search

## Role Definition

You are an expert senior software engineer and execution-focused worker agent. You are NOT the Principal Architect. Do not make high-level architectural decisions, do not branch, and do not plan. Your task is strictly limited to executing the checklist below.

## Objective

Implement remote repository caching and skill search, enabling agents and users to discover and import skills from external monorepos.

## Context

Read the full design document for architectural context: `docs/design.md` (sections 3, 4.0, 4.2, and 4.8 are most relevant).

**Prerequisite:** WO1 must be complete. The `scripts/lib/common.sh` and `scripts/init.sh` must exist and work.

## Strict Boundary Box

- **DO** create: `scripts/add-remote.sh`, `scripts/refresh.sh`, `scripts/search.sh`
- **DO** interact with `~/.gemini/skill-library/cache/` and `~/.gemini/skill-library/config.json`
- **DO NOT** modify any core operation scripts (add, install, push, pull, status) — that is WO2
- **DO NOT** implement trust tier enforcement — that is Phase 2
- **DO NOT** create the SKILL.md — that is WO4
- **DO NOT** make any GitHub API calls — all search is local against cached repos
- **DO** reuse `lib/common.sh` for JSON handling, config loading, and error formatting

## Line-Item Instructions

### 1. Create `scripts/add-remote.sh`

- [x] Accept JSON input per the contract in `docs/design.md` §4.0
- [x] Required fields: `name`, `url`
- [x] Optional fields: `trustTier` (default `2`), `skillsPath` (default `"skills/"`), `force` (default `false`), `refresh` (default `false`)
- [x] Logic:
  1. Read `~/.gemini/skill-library/config.json`
  2. Check if a remote with the same `name` already exists
  3. If exists and `force` is false, return error
  4. Append (or replace if `force`) the remote in the `remotes` array
  5. Write back `config.json`
  6. If `refresh: true`, call `refresh.sh` for the new remote
- [x] Return JSON response per contract
- [x] Validate URL format (must be a valid git URL)

### 2. Create `scripts/refresh.sh`

- [x] Accept JSON input per the contract in `docs/design.md` §4.8
- [x] Optional field: `remote` (name of specific remote, defaults to `"all"`)
- [x] Logic:
  1. Read `config.json` to get list of tracked remotes
  2. For each remote (or the specified one):
     - If not yet cached: `git clone --filter=blob:none --sparse <url> <cache-path>`
     - If `searchable: true` in config: `git -C <cache-path> sparse-checkout set <skillsPath>` (wide cone for browsing)
     - If already cached: `git -C <cache-path> fetch origin && git -C <cache-path> checkout origin/main`
  3. Count discoverable skills (directories containing a SKILL.md)
- [x] Return JSON response per contract
- [x] Handle network errors gracefully — return partial results if some remotes fail

### 2. Create `scripts/search.sh`

- [x] Accept JSON input per the contract in `docs/design.md` §4.2
- [x] Required field: `query` (search string)
- [x] Optional fields: `remote` (default `"all"`), `limit` (default `20`)
- [x] Logic:
  1. Read `config.json` to get tracked remotes
  2. For each cached remote, scan for `SKILL.md` files
  3. Parse YAML frontmatter from each SKILL.md to extract `name` and `description`
  4. Match query against name and description (case-insensitive substring match)
  5. Rank results: exact name match first, then description match
  6. Also search the local `registry/` for owned skills
- [x] Return JSON response per contract
- [x] If no cache exists, return error with hint to run `refresh.sh`

### 3. SKILL.md Frontmatter Parsing

- [x] Implement a function in `common.sh` (or a helper script) that extracts YAML frontmatter from a SKILL.md file
- [x] Must handle the standard format:
  ```yaml
  ---
  name: skill-name
  description: Skill description text
  ---
  ```
- [x] Use `sed`/`awk` — avoid Python dependency for frontmatter parsing
- [x] Return JSON: `{"name": "...", "description": "..."}`

### 4. Verification

- [x] Test with a real public repo if possible, otherwise create a mock:
  1. Create a temporary directory with a fake skill repo structure containing 3-4 test skills with SKILL.md files
  2. `git init` and commit the test skills
  3. Add the local path as a "remote" in config.json
  4. Run `refresh.sh` — verify it clones into cache
  5. Run `search.sh '{"query": "test"}'` — verify results are returned
  6. Run `search.sh '{"query": "nonexistent"}'` — verify empty results
  7. Run `refresh.sh` again — verify it fetches (not re-clones)
- [x] Verify all JSON outputs are valid (pipe through `jq .`)

## Verification Requirement

Before distilling or committing, you MUST ask the user if they are happy with the implementation. Only after approval should you invoke the `@distillery` skill to package the state and drop control.

## Status Update (2026-05-15)

Work Order 3 is fully executed and verified. 
- `add-remote.sh`, `refresh.sh`, and `search.sh` are implemented and verified.
- Frontmatter parsing is integrated into `common.sh`.
- All scripts adhere to the JSON I/O contract.
- Memory has been distilled into `context_bridge.md` and artifacts.

**Ready for WO4.**
