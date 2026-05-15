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

- [x] JSON output helper: `json_response()` — takes key-value pairs, outputs valid JSON to stdout
- [x] JSON error helper: `json_error()` — outputs `{"error": "message", "hint": "suggestion"}` to stderr and exits non-zero
- [x] Config loader: `load_config()` — reads `~/.gemini/skill-library/config.json`, exports key paths as shell vars
- [x] Path resolver: `resolve_skill_manager_home()` — returns `~/.gemini/skill-library` (respects `SKILL_MANAGER_HOME` env var override for testing)
- [x] GitHub URL parser: `parse_github_url()` — decomposes `https://github.com/org/repo/tree/branch/path` into `repo`, `branch`, `path` variables
- [x] SKILL.md frontmatter parser: `parse_frontmatter()` — extracts `name` and `description` from YAML frontmatter using sed/awk
- [x] `jq` dependency check: fail fast with helpful error if `jq` is not installed
- [x] Prerequisite: require bash 4+ or zsh for associative arrays
- [x] All functions should be sourceable via `. "$(dirname "$0")/lib/common.sh"`

### 2. Create `scripts/init.sh` — Bootstrap Script

- [x] Accept JSON input: `{}` (no required arguments)
- [x] Create `~/.gemini/skill-library/` directory
- [x] Create `~/.gemini/skill-library/registry/` and run `git init` inside it
- [x] Create `~/.gemini/skill-library/registry/registry.json` with schema:
  ```json
  {"version": 1, "skills": {}}
  ```
- [x] Create `~/.gemini/skill-library/config.json` with schema:
  ```json
  {
    "version": 1,
    "remotes": []
  }
  ```
- [x] Create `~/.gemini/skill-library/cache/` directory
- [x] If registry already exists, return error JSON (don't overwrite)
- [x] Add a `--force` flag (via JSON `{"force": true}`) to re-initialize
- [x] Return JSON response per the contract in `docs/design.md` §4.1

### 3. Create Directory Structure

- [x] Create the following directory tree within the project:
  ```
  .agents/skills/skill-manager/
  ├── scripts/
  │   ├── lib/
  │   │   └── common.sh
  │   └── init.sh
  └── references/
  ```

### 4. Verification

- [x] Run `scripts/init.sh '{}'` — verify it creates the expected directory structure
- [x] Run it again — verify it returns an error (already initialized)
- [x] Run with `'{"force": true}'` — verify it re-initializes
- [x] Verify all JSON outputs are valid (pipe through `jq .`)
- [x] Verify `common.sh` can be sourced without errors
- [x] Run `shellcheck scripts/init.sh scripts/lib/common.sh` if available

## Verification Requirement

Before distilling or committing, you MUST ask the user if they are happy with the implementation. Only after approval should you invoke the `@distillery` skill to package the state and drop control.

## Status Update (2026-05-15)

Work Order 1 is **COMPLETED**.
The foundation for the Skill Manager is now in place. All core utilities for JSON handling, configuration management, and environment initialization have been implemented and verified. The system is ready for WO2 (Core Skill Operations).
