# Skill Manager: Design Document

> **Status:** Approved Architecture  
> **Author:** Principal Architect  
> **Date:** 2026-05-15  
> **Inputs:** [requirements.md](requirements.md), [concept.md](concept.md), architectural options analysis, design discussion

---

## 1. Executive Summary

The Skill Manager is a portable system for curating, versioning, and propagating AI skills across multiple projects. AI skills are plain-text instruction files (SKILL.md) that live in `.agents/skills/` within each project.

**Chosen architecture:** **Skill-as-Toolbox** — a `skill-manager` skill (SKILL.md + shell scripts with structured JSON I/O) that agents invoke directly via `run_command`. No MCP server, no daemon, no git submodules.

### Why This Architecture

The guiding principle from requirements.md states:

> *"The execution engine is an intelligent LLM... The system prioritizes simplicity, rapid evolution, and plain-text readability over rigid programmatic execution chains."*

The skill-as-toolbox approach is the purest expression of this principle. The agent reads a SKILL.md to understand available operations, then calls shell scripts that accept JSON arguments and return JSON responses — structurally identical to MCP tools, but with zero infrastructure.

### Alternatives Evaluated and Rejected

| Option | Why Rejected |
|---|---|
| **Git Submodule + Sparse-Checkout CLI** | Submodule complexity buys nothing over plain file copy + origin metadata. Brittle, hard to debug, merge-conflict magnet. |
| **Persistent MCP Daemon** | Correct long-term destination but premature. Introduces launchd, socket management, crash recovery — significant operational overhead for a system that doesn't yet exist. |
| **stdio MCP Server** | Structurally equivalent to skill scripts with JSON I/O, but requires MCP server setup in every agent host. The SKILL.md already serves as the tool catalog. MCP becomes a Phase 3 optimisation if needed. |

---

## 2. Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│  AI Agent (Antigravity / Claude Desktop / Claude Code)      │
│                                                             │
│  User: "Find me skills for embedded systems"                │
│       │                                                     │
│       ▼                                                     │
│  ┌──────────────────────────────────────────┐               │
│  │  SKILL.md (skill-manager)               │               │
│  │  "Run scripts/search.sh with JSON arg"  │               │
│  └────────────────┬─────────────────────────┘               │
│                   │ run_command                              │
│                   ▼                                         │
│  ┌──────────────────────────────────────────┐               │
│  │  scripts/search.sh                      │               │
│  │  IN:  {"query": "embedded", "limit": 10}│               │
│  │  OUT: {"results": [...], "total": 3}    │               │
│  └────────────────┬─────────────────────────┘               │
└───────────────────┼─────────────────────────────────────────┘
                    │
                    ▼
┌─────────────────────────────────────────────────────────────┐
│  ~/.gemini/skill-library/                (Global Home)             │
│                                                             │
│  ├── config.json                  (tracked repos, defaults) │
│  ├── registry/                    (Git repo → GitHub)       │
│  │   ├── registry.json            (origin tracking)         │
│  │   ├── distillery/SKILL.md                                │
│  │   ├── systematic-debugging/SKILL.md                      │
│  │   └── principal-architect/SKILL.md                       │
│  └── cache/                       (shallow remote clones)   │
│      ├── antigravity-skillrepo/                             │
│      └── anthropic-skills/                                  │
└─────────────────────────────────────────────────────────────┘
                    │
                    │  install / push
                    ▼
┌─────────────────────────────────────────────────────────────┐
│  project-foo/.agents/                                       │
│                                                             │
│  ├── skills.json                  (project manifest)        │
│  └── skills/                      (physical copies)         │
│      ├── distillery/SKILL.md                                │
│      ├── skill-manager/SKILL.md   (self-managing)           │
│      └── prompt-eng/SKILL.md                                │
└─────────────────────────────────────────────────────────────┘
```

### Key Design Principles

1. **Self-Dogfooding:** The skill-manager is itself a skill, managed by the system it creates.
2. **JSON I/O:** All scripts accept JSON arguments and return JSON responses, mirroring MCP tool contracts for future upgrade path.
3. **Physical Files Only:** All skill files are physical copies (no symlinks) to satisfy agent sandbox constraints.
4. **Explicit Propagation:** Changes flow between projects via explicit `push` / `pull` / `install` commands. No background processes.
5. **Registry as Git Repo:** The global registry at `~/.gemini/skill-library/registry/` is a standard Git repo, pushable to GitHub for cross-machine backup.

---

## 3. Data Model

### 3.1 Global Home (`~/.gemini/skill-library/`)

| Path | Type | Purpose |
|---|---|---|
| `config.json` | JSON | Global configuration: tracked remote repos, trust defaults |
| `registry/` | Git repo | Master collection of all owned/imported skills |
| `registry/registry.json` | JSON | Origin tracking for each skill (source URL, commit hash, trust tier) |
| `registry/<skill-name>/` | Directory | Skill contents (SKILL.md + assets) |
| `cache/` | Directory | Shallow clones of remote monorepos for search/import |
| `cache/<repo-name>/` | Git repo | Filtered clone of a remote skill repository |

### 3.2 `config.json` — Global Configuration

```json
{
  "version": 1,
  "registryPath": "~/.gemini/skill-library/registry",
  "cachePath": "~/.gemini/skill-library/cache",
  "remotes": [
    {
      "name": "antigravity-skillrepo",
      "url": "https://github.com/antigravity/skillrepo.git",
      "defaultTrust": 1,
      "skillsPath": "skills/"
    },
    {
      "name": "anthropic-skills",
      "url": "https://github.com/anthropics/skills.git",
      "defaultTrust": 2,
      "skillsPath": "skills/"
    }
  ]
}
```

### 3.3 `registry.json` — Origin Tracking

Lives inside `registry/` and tracks the provenance of every skill:

```json
{
  "version": 1,
  "skills": {
    "distillery": {
      "type": "authored",
      "createdAt": "2026-05-10T12:00:00Z"
    },
    "prompt-engineering": {
      "type": "imported",
      "origin": {
        "remote": "antigravity-skillrepo",
        "path": "skills/prompt-engineering",
        "pinnedHash": "abc123def456",
        "importedAt": "2026-05-15T10:00:00Z"
      },
      "trustTier": 2
    }
  }
}
```

### 3.4 Project Manifest (`skills.json`)

Lives in each project's `.agents/` directory:

```json
{
  "version": 1,
  "skills": [
    "distillery",
    "systematic-debugging",
    "skill-manager",
    "prompt-engineering"
  ]
}
```

This is intentionally a simple list. The registry.json in the global home holds the full provenance metadata. The project manifest just declares "which skills do I need."

### 3.5 Skill Directory Structure

Each skill follows the established convention:

```
<skill-name>/
├── SKILL.md              (required — frontmatter + instructions)
├── scripts/              (optional — executable tools)
├── references/           (optional — loaded on demand)
└── assets/               (optional — templates, configs)
```

---

## 4. Script Interface Contracts

Each script mirrors a planned MCP tool. All scripts:
- Accept a single JSON argument as the first positional parameter (`$1`)
- Write a JSON response to stdout
- Write human-readable errors to stderr
- Use exit code 0 for success, non-zero for failure
- Are idempotent where possible

### 4.0 `scripts/add-remote.sh`

**Purpose:** Register a new remote skill repository in `config.json`.

```
Input:  {"name": "anthropic-skills", "url": "https://github.com/anthropics/skills.git", "trustTier": 2, "skillsPath": "skills/"}
Output: {"status": "added", "name": "anthropic-skills", "url": "https://github.com/anthropics/skills.git", "trustTier": 2, "totalRemotes": 2}
Error:  {"error": "Remote 'anthropic-skills' already exists", "hint": "Use force:true to update"}
```

**Behaviour:**
1. Read `~/.gemini/skill-library/config.json`
2. Check if a remote with the same `name` already exists
3. If not, append to the `remotes` array with fields: `name`, `url`, `defaultTrust`, `skillsPath`
4. Write back `config.json`
5. If `{"force": true}`, overwrite an existing remote with the same name
6. Optionally trigger a `refresh.sh` for the newly added remote if `{"refresh": true}`

### 4.1 `scripts/init.sh`

**Purpose:** Initialize the global `~/.gemini/skill-library/` directory structure and registry.

```
Input:  {} (no arguments)
Output: {"status": "initialized", "registryPath": "~/.gemini/skill-library/registry", "created": ["config.json", "registry/", "cache/"]}
Error:  {"error": "Registry already exists at ~/.gemini/skill-library/registry"}
```

**Behaviour:**
1. Create `~/.gemini/skill-library/` if it doesn't exist
2. Create `registry/` and `git init` inside it
3. Create `registry/registry.json` with empty skills map
4. Create `config.json` with defaults
5. Create `cache/` directory

### 4.2 `scripts/search.sh`

**Purpose:** Search cached remote repos for skills matching a query.

```
Input:  {"query": "embedded systems", "remote": "all", "limit": 20}
Output: {
  "results": [
    {
      "name": "embedded-systems",
      "description": "Expert skill for embedded C/C++ development...",
      "remote": "antigravity-skillrepo",
      "path": "skills/embedded-systems",
      "latestHash": "def789..."
    }
  ],
  "total": 1,
  "cached": true
}
Error:  {"error": "No cached repos found. Run refresh first.", "hint": "scripts/refresh.sh"}
```

**Behaviour:**
1. Read `config.json` to get list of tracked remotes
2. Search `cache/<remote>/` directories for SKILL.md files whose name, description, or content match the query (case-insensitive grep)
3. Parse SKILL.md frontmatter to extract name + description
4. Return ranked results

### 4.3 `scripts/add.sh`

**Purpose:** Add a skill to the current project from registry or remote cache.

```
Input:  {"name": "prompt-engineering", "source": "antigravity-skillrepo", "project": "/path/to/project"}
Output: {
  "status": "added",
  "name": "prompt-engineering",
  "source": "cache",
  "installedTo": "/path/to/project/.agents/skills/prompt-engineering",
  "hash": "abc123..."
}
Error:  {"error": "Skill 'foo' not found in registry or cache"}
```

**Behaviour:**
1. Look for the skill in `registry/` first (already owned/imported)
2. If not found, look in `cache/<source>/`
3. Copy the skill directory into `registry/` (if from cache)
4. Update `registry/registry.json` with origin metadata
5. Copy the skill directory into the project's `.agents/skills/`
6. Update the project's `.agents/skills.json` manifest

### 4.4 `scripts/install.sh`

**Purpose:** Materialize all skills listed in a project's `skills.json` from the registry.

```
Input:  {"project": "/path/to/project"}
Output: {
  "status": "installed",
  "skills": [
    {"name": "distillery", "status": "up-to-date"},
    {"name": "prompt-engineering", "status": "installed"}
  ],
  "total": 2
}
Error:  {"error": "Skill 'foo' listed in skills.json but not found in registry"}
```

**Behaviour:**
1. Read project's `.agents/skills.json`
2. For each listed skill, copy from `registry/<skill-name>/` → project's `.agents/skills/<skill-name>/`
3. Report status (installed, up-to-date, missing)

### 4.5 `scripts/push.sh`

**Purpose:** Copy modified skills from project back to registry and optionally push to GitHub.

```
Input:  {"project": "/path/to/project", "skills": ["distillery"], "remote": false}
Output: {
  "status": "pushed",
  "skills": [
    {"name": "distillery", "status": "updated", "filesChanged": 2}
  ],
  "committed": true,
  "commitHash": "abc123...",
  "remotePushed": false
}
```

**Behaviour:**
1. For each specified skill (or all if not specified), compare project's copy with registry copy
2. Copy changed files from project → registry
3. `git add` and `git commit` in registry with auto-generated message
4. If `remote: true`, `git push` to GitHub

### 4.6 `scripts/pull.sh`

**Purpose:** Copy skills from registry into project (reverse of push).

```
Input:  {"project": "/path/to/project", "skills": ["distillery"]}
Output: {
  "status": "pulled",
  "skills": [
    {"name": "distillery", "status": "updated", "filesChanged": 1}
  ]
}
```

**Behaviour:**
1. For each specified skill, copy from registry → project
2. Report which files changed

### 4.7 `scripts/status.sh`

**Purpose:** Show installed skills with version and sync status.

```
Input:  {"project": "/path/to/project"}
Output: {
  "skills": [
    {
      "name": "distillery",
      "type": "authored",
      "syncStatus": "modified-locally",
      "registryHash": "abc...",
      "projectHash": "def...",
      "trustTier": null
    },
    {
      "name": "prompt-engineering",
      "type": "imported",
      "syncStatus": "up-to-date",
      "origin": "antigravity-skillrepo",
      "trustTier": 2,
      "updateAvailable": true,
      "latestRemoteHash": "ghi..."
    }
  ]
}
```

**Behaviour:**
1. Read project's `skills.json` and compare with registry state
2. For imported skills, compare `pinnedHash` with latest in cache
3. Compute sync status: `up-to-date`, `modified-locally`, `registry-ahead`, `diverged`

### 4.8 `scripts/refresh.sh`

**Purpose:** Update (or initially clone) remote repo caches.

```
Input:  {"remote": "all"}
Output: {
  "refreshed": [
    {"name": "antigravity-skillrepo", "status": "updated", "newSkills": 3},
    {"name": "anthropic-skills", "status": "cloned", "totalSkills": 15}
  ]
}
```

**Behaviour:**
1. Read `config.json` for tracked remotes
2. For each remote: if not yet cached, do `git clone --filter=blob:none --sparse`; if cached, do `git fetch` + `git checkout`
3. Report results

### 4.9 `scripts/update.sh` (Phase 2)

**Purpose:** Check for and apply updates to imported skills, respecting trust tiers.

```
Input:  {"project": "/path/to/project", "skill": "prompt-engineering"}
Output: {
  "name": "prompt-engineering",
  "currentHash": "abc...",
  "latestHash": "def...",
  "trustTier": 2,
  "action": "requires-approval",
  "diffSummary": "Changed: SKILL.md (+15, -3), scripts/analyze.py (+42, -10)"
}
```

---

## 5. The `skill-manager` Skill

The SKILL.md acts as the tool catalog — the equivalent of MCP tool definitions. It instructs the agent:
- When to use each script
- What JSON arguments to pass
- How to interpret the JSON response
- When to chain operations (e.g., `refresh` before `search` if cache is empty)

The SKILL.md uses **progressive disclosure**:
- Level 1: Frontmatter (name + description) — always in agent context (~100 words)
- Level 2: SKILL.md body — command reference and workflow guidance (~300 lines)
- Level 3: `references/` — detailed specs for registry format, trust tiers, etc.

### Skill Directory Layout

```
skill-manager/
├── SKILL.md                      ← agent instructions + command reference
├── scripts/
│   ├── init.sh                   ← initialize ~/.gemini/skill-library/
│   ├── search.sh                 ← search cached repos
│   ├── add.sh                    ← add skill to project
│   ├── install.sh                ← materialize skills from registry
│   ├── push.sh                   ← project edits → registry
│   ├── pull.sh                   ← registry → project
│   ├── status.sh                 ← show sync status
│   ├── refresh.sh                ← update remote caches
│   ├── add-remote.sh             ← register a remote skill repo
│   └── update.sh                 ← apply updates (Phase 2)
├── references/
│   ├── registry-format.md        ← registry.json spec
│   └── trust-tiers.md            ← tier enforcement rules
└── lib/
    └── common.sh                 ← shared functions (JSON parsing, error handling)
```

---

## 6. Propagation Model

### 6.1 Authored Skills (Bidirectional)

```
Project A                  Registry                  Project B
   │                          │                          │
   │  (user edits skill)      │                          │
   │────── push ─────────────►│                          │
   │                          │                          │
   │                          │◄────── pull ─────────────│
   │                          │         (agent/user)     │
```

### 6.2 Imported Skills (Unidirectional from remote)

```
Remote Repo               Cache                    Registry              Project
   │                        │                         │                     │
   │──── refresh ──────────►│                         │                     │
   │                        │                         │                     │
   │                        │──── update (tier) ─────►│                     │
   │                        │                         │                     │
   │                        │                         │──── install ───────►│
```

### 6.3 Cross-Machine via GitHub

```
Machine A                  GitHub (registry remote)   Machine B
   │                              │                      │
   │──── push --remote ──────────►│                      │
   │                              │                      │
   │                              │◄──── git pull ───────│
   │                              │   (or skill pull)    │
```

---

## 7. Phased Implementation

The project is decomposed into four work orders, designed for sequential execution by worker agents.

### Phase Overview

| WO | Title | Scope | Dependencies | Estimated Effort |
|---|---|---|---|---|
| WO1 | Foundation & Registry | `init.sh`, `config.json`, `registry.json`, directory structure, `lib/common.sh` | None | ~3 hours |
| WO2 | Core Skill Operations | `add.sh`, `install.sh`, `push.sh`, `pull.sh`, `status.sh`, `skills.json` | WO1 | ~4 hours |
| WO3 | Remote Cache & Search | `add-remote.sh`, `refresh.sh`, `search.sh`, remote repo cloning, search index | WO1 | ~3 hours |
| WO4 | SKILL.md & Integration | SKILL.md authoring, end-to-end testing, self-bootstrapping verification | WO1, WO2, WO3 | ~3 hours |

### WO1: Foundation & Registry

**Objective:** Establish the global `~/.gemini/skill-library/` directory structure, configuration format, and shared script library.

**Deliverables:**
- [ ] `scripts/init.sh` — creates directory structure, initializes git repo
- [ ] `lib/common.sh` — shared functions: JSON parsing (via `jq`), error formatting, path resolution, config loading
- [ ] `config.json` schema and default generation
- [ ] `registry/registry.json` schema and empty initialization
- [ ] Unit validation: run `init.sh`, verify directory structure, verify git repo, verify JSON files parse correctly

**Boundary Box:** Do not implement any skill operations (add/install/push/pull). Do not touch remote repos. This WO is purely local scaffolding.

### WO2: Core Skill Operations

**Objective:** Implement the five core operations that move skills between registry and project workspace.

**Deliverables:**
- [ ] `scripts/add.sh` — add a skill from registry or cache to a project
- [ ] `scripts/install.sh` — materialize all skills from registry into project
- [ ] `scripts/push.sh` — copy project edits to registry, git commit
- [ ] `scripts/pull.sh` — copy registry skills to project
- [ ] `scripts/status.sh` — report sync status per skill
- [ ] Project-side `skills.json` creation and management
- [ ] Integration test: init registry → add a local skill → install into a test project → modify → push back → verify registry updated

**Boundary Box:** Only work with skills already present in the local registry. Remote/cache operations are WO3. Trust tiers are Phase 2.

### WO3: Remote Cache & Search

**Objective:** Implement remote repository caching and skill search.

**Deliverables:**
- [ ] `scripts/refresh.sh` — clone or fetch remote repos into `cache/`
- [ ] `scripts/search.sh` — search cached repos by keyword, parse SKILL.md frontmatter
- [ ] Shallow clone with `--filter=blob:none` for efficiency
- [ ] `config.json` remote tracking integration
- [ ] Integration test: add a remote to config → refresh → search → verify results include skills from remote

**Boundary Box:** Search is local-only (searches cache directory). No GitHub API calls. No trust tier enforcement (Phase 2).

### WO4: SKILL.md & Integration

**Objective:** Author the SKILL.md that teaches agents how to use the skill-manager, and verify end-to-end self-bootstrapping.

**Deliverables:**
- [ ] `SKILL.md` — complete agent instructions with command reference
- [ ] `references/registry-format.md` — detailed registry.json spec
- [ ] `references/trust-tiers.md` — trust tier spec (placeholder for Phase 2 implementation)
- [ ] Self-bootstrapping test: the `skill-manager` skill must be addable to the registry and installable into a project using its own scripts
- [ ] End-to-end scenario: agent reads SKILL.md → runs search → adds a skill → installs → pushes edits → pulls to another project

**Boundary Box:** Do not implement trust tier enforcement logic. Do not build any MCP server. Focus on the SKILL.md quality and integration testing.

---

## 8. Future Phases (Post-MVP)

### Phase 2: Trust Engine & Update Management

- `scripts/update.sh` with Tier 1/2/3 enforcement
- Diff generation for Tier 3 review
- `registry.json` trust tier tracking
- Warm cache with scheduled `refresh`

### Phase 3: MCP Server (If Warranted)

If the skill-as-toolbox approach proves insufficient (token cost, reliability, proactive notifications), wrap the proven scripts in an MCP server:

```
MCP Server handler → shells out to → same scripts
```

The scripts are the implementation. The MCP server is a transport optimisation.

### Phase 4: Background Sync (If Warranted)

Session-scoped file watcher (`skill watch`) or launchd daemon for automatic propagation between projects and registry.

---

## 9. Design Decisions Log

| # | Decision | Rationale |
|---|---|---|
| D1 | Skill-as-toolbox over MCP server | Agent is the execution engine. SKILL.md = tool catalog. Zero infrastructure. Self-dogfooding. |
| D2 | JSON I/O for all scripts | Mirrors MCP tool contracts. Enables future MCP wrapping without rewrite. |
| D3 | No git submodules | Plain file copy + origin metadata in `registry.json` provides equivalent traceability with dramatically less complexity. |
| D4 | No daemon/watcher in MVP | Explicit push/pull is simpler, more debuggable, and covers 90% of use cases. |
| D5 | Registry as Git repo on GitHub | Cross-machine backup via standard git push/pull. No custom sync infrastructure. |
| D6 | Flat skill namespace | No sub-directory namespacing (`@org/skill`). Collision = user must rename. Matches `.agents/skills/` flat convention. |
| D7 | Progressive disclosure in SKILL.md | Keep body under ~300 lines. Detailed specs in `references/`. Minimises token cost per session. |
| D8 | `jq` as JSON dependency | All scripts use `jq` for JSON parsing. It's ubiquitous on macOS (via Homebrew) and Linux. Single external dependency. |
| D9 | Global home at `~/.gemini/skill-library/` | Inside the `~/.gemini/` directory tree, which is always within the AI agent's sandbox permissions. Ensures scripts can read/write the registry and cache without manual permission grants. Override via `SKILL_MANAGER_HOME` env var for testing or non-standard setups. |
