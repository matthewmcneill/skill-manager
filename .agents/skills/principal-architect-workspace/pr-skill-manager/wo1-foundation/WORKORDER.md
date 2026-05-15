---
name: skill-manager-wo1
description: Handoff instructions for Work Order 1 — Foundation & Registry
---

# WO1: Foundation & Registry

## Role Definition

You are an expert senior software engineer and execution-focused worker agent. You are NOT the Principal Architect. Do not make high-level architectural decisions, do not branch, and do not plan. Your task is strictly limited to executing the checklist below.

## Objective

Establish the global `~/.gemini/skill-library/` directory structure, configuration format, shared script library, and the `init.sh` script that bootstraps the entire system.

## Context

Read the full design document for architectural context: `docs/design.md` (sections 3 and 4.1 are most relevant to this WO).

## Strict Boundary Box

- **DO** create: `scripts/init.sh`, `scripts/lib/common.sh`, directory scaffolding
- **DO NOT** implement any skill operations (add, install, push, pull, search, status, refresh)
- **DO NOT** touch remote repositories or implement any caching
- **DO NOT** create the SKILL.md — that is WO4
- **DO** ensure all scripts are executable (`chmod +x`)

## Line-Item Instructions

### 1. Create `scripts/lib/common.sh` — Shared Utilities

- [ ] JSON output helper: `json_response()` — takes key-value pairs, outputs valid JSON to stdout
- [ ] JSON error helper: `json_error()` — outputs `{"error": "message", "hint": "suggestion"}` to stderr and exits non-zero
- [ ] Config loader: `load_config()` — reads `~/.gemini/skill-library/config.json`, exports key paths as shell vars
- [ ] Path resolver: `resolve_skill_manager_home()` — returns `~/.gemini/skill-library` (respects `SKILL_MANAGER_HOME` env var override for testing)
- [ ] GitHub URL parser: `parse_github_url()` — decomposes `https://github.com/org/repo/tree/branch/path` into `repo`, `branch`, `path` variables
- [ ] SKILL.md frontmatter parser: `parse_frontmatter()` — extracts `name` and `description` from YAML frontmatter using sed/awk
- [ ] `jq` dependency check: fail fast with helpful error if `jq` is not installed
- [ ] Prerequisite: require bash 4+ or zsh for associative arrays
- [ ] All functions should be sourceable via `. "$(dirname "$0")/lib/common.sh"`

### 2. Create `scripts/init.sh` — Bootstrap Script

- [ ] Accept JSON input: `{}` (no required arguments)
- [ ] Create `~/.gemini/skill-library/` directory
- [ ] Create `~/.gemini/skill-library/registry/` and run `git init` inside it
- [ ] Create `~/.gemini/skill-library/registry/registry.json` with schema:
  ```json
  {"version": 1, "skills": {}}
  ```
- [ ] Create `~/.gemini/skill-library/config.json` with schema:
  ```json
  {
    "version": 1,
    "remotes": []
  }
  ```
- [ ] Create `~/.gemini/skill-library/cache/` directory
- [ ] If registry already exists, return error JSON (don't overwrite)
- [ ] Add a `--force` flag (via JSON `{"force": true}`) to re-initialize
- [ ] Return JSON response per the contract in `docs/design.md` §4.1

### 3. Create Directory Structure

- [ ] Create the following directory tree within the project:
  ```
  .agents/skills/skill-manager/
  ├── scripts/
  │   ├── lib/
  │   │   └── common.sh
  │   └── init.sh
  └── references/
  ```

### 4. Verification

- [ ] Run `scripts/init.sh '{}'` — verify it creates the expected directory structure
- [ ] Run it again — verify it returns an error (already initialized)
- [ ] Run with `'{"force": true}'` — verify it re-initializes
- [ ] Verify all JSON outputs are valid (pipe through `jq .`)
- [ ] Verify `common.sh` can be sourced without errors
- [ ] Run `shellcheck scripts/init.sh scripts/lib/common.sh` if available

## Verification Requirement

Before distilling or committing, you MUST ask the user if they are happy with the implementation. Only after approval should you invoke the `@distillery` skill to package the state and drop control.
