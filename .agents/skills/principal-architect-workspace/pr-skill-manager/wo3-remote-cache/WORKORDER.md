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

- [ ] Accept JSON input per the contract in `docs/design.md` §4.0
- [ ] Required fields: `name`, `url`
- [ ] Optional fields: `trustTier` (default `2`), `skillsPath` (default `"skills/"`), `force` (default `false`), `refresh` (default `false`)
- [ ] Logic:
  1. Read `~/.gemini/skill-library/config.json`
  2. Check if a remote with the same `name` already exists
  3. If exists and `force` is false, return error
  4. Append (or replace if `force`) the remote in the `remotes` array
  5. Write back `config.json`
  6. If `refresh: true`, call `refresh.sh` for the new remote
- [ ] Return JSON response per contract
- [ ] Validate URL format (must be a valid git URL)

### 2. Create `scripts/refresh.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.8
- [ ] Optional field: `remote` (name of specific remote, defaults to `"all"`)
- [ ] Logic:
  1. Read `config.json` to get list of tracked remotes
  2. For each remote (or the specified one):
     - If not yet cached: `git clone --filter=blob:none --sparse <url> <cache-path>`
     - If `searchable: true` in config: `git -C <cache-path> sparse-checkout set <skillsPath>` (wide cone for browsing)
     - If already cached: `git -C <cache-path> fetch origin && git -C <cache-path> checkout origin/main`
  3. Count discoverable skills (directories containing a SKILL.md)
- [ ] Return JSON response per contract
- [ ] Handle network errors gracefully — return partial results if some remotes fail

### 2. Create `scripts/search.sh`

- [ ] Accept JSON input per the contract in `docs/design.md` §4.2
- [ ] Required field: `query` (search string)
- [ ] Optional fields: `remote` (default `"all"`), `limit` (default `20`)
- [ ] Logic:
  1. Read `config.json` to get tracked remotes
  2. For each cached remote, scan for `SKILL.md` files
  3. Parse YAML frontmatter from each SKILL.md to extract `name` and `description`
  4. Match query against name and description (case-insensitive substring match)
  5. Rank results: exact name match first, then description match
  6. Also search the local `registry/` for owned skills
- [ ] Return JSON response per contract
- [ ] If no cache exists, return error with hint to run `refresh.sh`

### 3. SKILL.md Frontmatter Parsing

- [ ] Implement a function in `common.sh` (or a helper script) that extracts YAML frontmatter from a SKILL.md file
- [ ] Must handle the standard format:
  ```yaml
  ---
  name: skill-name
  description: Skill description text
  ---
  ```
- [ ] Use `sed`/`awk` — avoid Python dependency for frontmatter parsing
- [ ] Return JSON: `{"name": "...", "description": "..."}`

### 4. Verification

- [ ] Test with a real public repo if possible, otherwise create a mock:
  1. Create a temporary directory with a fake skill repo structure containing 3-4 test skills with SKILL.md files
  2. `git init` and commit the test skills
  3. Add the local path as a "remote" in config.json
  4. Run `refresh.sh` — verify it clones into cache
  5. Run `search.sh '{"query": "test"}'` — verify results are returned
  6. Run `search.sh '{"query": "nonexistent"}'` — verify empty results
  7. Run `refresh.sh` again — verify it fetches (not re-clones)
- [ ] Verify all JSON outputs are valid (pipe through `jq .`)

## Verification Requirement

Before distilling or committing, you MUST ask the user if they are happy with the implementation. Only after approval should you invoke the `@distillery` skill to package the state and drop control.
