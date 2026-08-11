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
│  ~/.gemini/skill-library/           (Global Library)        │
│                                                             │
│  ├── config.json              (tracked remotes)             │
│  ├── registry/                (Git repo → YOUR GitHub)      │
│  │   ├── registry.json        (origin + fork tracking)      │
│  │   ├── distillery/          (authored)                    │
│  │   └── firebase-basics/     (forked from google/skills)   │
│  └── cache/                   (sparse remote clones)        │
│      ├── antigravity-skillrepo/ (wide cone — searchable)    │
│      └── google-skills/         (narrow cone — one skill)   │
└─────────────────────────────────────────────────────────────┘
                    │
                    │  install / push
                    ▼
┌─────────────────────────────────────────────────────────────┐
│  project-foo/.agents/skills/                                │
│                                                             │
│  ├── skill-manager/           (the skill itself)            │
│  ├── skill-manager-workspace/                               │
│  │   └── workspace.json       (library ptr + provenance)    │
│  ├── distillery/              (physical copy)               │
│  └── firebase-basics/         (physical copy)               │
└─────────────────────────────────────────────────────────────┘
```

### Key Design Principles

1. **Self-Dogfooding:** The skill-manager is itself a skill, managed by the system it creates.
2. **JSON I/O:** All scripts accept JSON arguments and return JSON responses, mirroring MCP tool contracts for future upgrade path.
3. **Physical Files Only:** All skill files are physical copies (no symlinks) to satisfy agent sandbox constraints.
4. **Explicit Propagation:** Changes flow between projects via explicit `push` / `pull` / `install` commands. No background processes.
5. **Registry as Git Repo:** The global registry at `~/.gemini/skill-library/registry/` is a standard Git repo, pushable to GitHub for cross-machine backup.
6. **Portable Provenance:** Each project carries a `workspace.json` with full origin metadata — a new machine can reproduce the exact skill set from this file alone.

---

## 3. Data Model

### 3.1 Three-Tier Data Model

```
┌─────────────────────────────────────────────────────────────┐
│  GLOBAL: ~/.gemini/skill-library/           (your library)  │
│  ├── config.json          (tracked remotes)                 │
│  ├── registry/            (Git repo → YOUR GitHub)          │
│  │   ├── registry.json    (global origin tracking)          │
│  │   ├── distillery/      (authored)                        │
│  │   └── firebase-basics/ (forked from google/skills)       │
│  └── cache/               (sparse clones of remote repos)   │
│      ├── google-skills/   (sparse: only checked-out skills) │
│      └── anthropic-skills/(sparse: full skills/ cone)       │
├─────────────────────────────────────────────────────────────┤
│  PROJECT: .agents/skills/skill-manager-workspace/           │
│  └── workspace.json       (library pointer + provenance)    │
├─────────────────────────────────────────────────────────────┤
│  PROJECT: .agents/skills/                                   │
│  ├── skill-manager/       (the skill itself)                │
│  ├── distillery/          (physical copy from registry)     │
│  └── firebase-basics/     (physical copy from registry)     │
└─────────────────────────────────────────────────────────────┘
```

### 3.2 Global Home (`~/.gemini/skill-library/`)

| Path | Type | Purpose |
|---|---|---|
| `config.json` | JSON | Global config: tracked remote repos, trust defaults |
| `registry/` | Git repo | Your personal skill collection (authored + imported + forked), pushable to GitHub |
| `registry/registry.json` | JSON | Global origin tracking for all skills |
| `registry/<skill-name>/` | Directory | Skill contents (SKILL.md + assets) |
| `cache/` | Directory | Sparse clones of remote repos |
| `cache/<repo-name>/` | Git repo | `--filter=blob:none --sparse` clone, cone widened per skill |

### 3.3 `config.json` — Global Configuration

```json
{
  "version": 1,
  "remotes": [
    {
      "name": "antigravity-skillrepo",
      "url": "https://github.com/antigravity/skillrepo.git",
      "defaultTrust": 1,
      "skillsPath": "skills/",
      "searchable": true
    },
    {
      "name": "google-skills",
      "url": "https://github.com/google/skills.git",
      "defaultTrust": 2,
      "skillsPath": "skills/",
      "searchable": true
    }
  ]
}
```

The `searchable: true` flag indicates a trusted repo whose entire `skillsPath` is checked out in cache for browsing. One-off imports create cache entries with `searchable: false`.

### 3.4 `registry.json` — Global Origin Tracking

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
        "repo": "https://github.com/antigravity/skillrepo.git",
        "branch": "main",
        "path": "skills/prompt-engineering",
        "pinnedHash": "abc123def456",
        "importedAt": "2026-05-15T10:00:00Z"
      },
      "trustTier": 1
    },
    "firebase-basics": {
      "type": "forked",
      "origin": {
        "repo": "https://github.com/google/skills.git",
        "branch": "main",
        "path": "skills/cloud/firebase-basics",
        "forkedFromHash": "abc123",
        "forkedAt": "2026-05-15T14:00:00Z"
      },
      "trustTier": 3
    }
  }
}
```

### 3.5 Three Skill Types

| Type | Meaning | Update Behaviour |
|---|---|---|
| `authored` | Created from scratch by you | No upstream to check |
| `imported` | Unmodified copy from upstream | Can auto-update (respecting trust tier) |
| `forked` | Imported then modified locally | Show upstream diff, user decides to merge or ignore |

Transition: when `push.sh` detects modifications to an `imported` skill, it automatically flips the type to `forked` and records the fork-point hash.

### 3.6 `workspace.json` — Repo-Local Workspace

Lives in `.agents/skills/skill-manager-workspace/` and is **committed to the project repo**. This is the portable provenance record — when someone clones the repo, this file tells `skill install` exactly where to get each skill.

```json
{
  "version": 1,
  "library": "~/.gemini/skill-library",
  "skills": {
    "distillery": {
      "type": "authored",
      "origin": {
        "repo": "https://github.com/you/skill-registry.git",
        "branch": "main",
        "path": "distillery",
        "pinnedHash": "abc123"
      }
    },
    "firebase-basics": {
      "type": "forked",
      "origin": {
        "repo": "https://github.com/google/skills.git",
        "branch": "main",
        "path": "skills/cloud/firebase-basics",
        "forkedFromHash": "def456",
        "forkedAt": "2026-05-15T14:00:00Z"
      },
      "trustTier": 3
    }
  }
}
```

This replaces the old bare-list `skills.json`. It provides:
- **Library pointer** — which global library to sync with (overridable per-machine)
- **Full provenance per skill** — origin repo, branch, path, pinned hash
- **Portable installs** — a new machine can `skill install` from this file alone

### 3.7 Cache Model (Sparse Checkout)

All remote repos use `git clone --filter=blob:none --sparse`:

| Acquisition Mode | Sparse Cone | Searchable |
|---|---|---|
| **Trusted repo** (`add-remote`) | Wide — entire `skillsPath/` dir | ✅ Yes — all SKILL.md files materialized |
| **One-off URL import** (`add --url`) | Narrow — single skill path | ❌ No — only the imported skill |

If a one-off import hits a repo that's already cached (e.g., from a trusted remote), the existing cone is widened with `sparse-checkout add` — no re-clone needed.

### 3.8 Skill Directory Structure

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

**Purpose:** Add a skill to the current project from registry, cache, or a direct GitHub URL.

**Mode 1 — From tracked remote:**
```
Input:  {"name": "prompt-engineering", "source": "antigravity-skillrepo", "project": "/path/to/project"}
Output: {"status": "added", "name": "prompt-engineering", "source": "cache", "installedTo": "...", "hash": "abc123..."}
```

**Mode 2 — Direct URL import:**
```
Input:  {"url": "https://github.com/google/skills/tree/main/skills/cloud/firebase-basics", "project": "/path/to/project"}
Output: {"status": "added", "name": "firebase-basics", "source": "url", "installedTo": "...", "hash": "def456..."}
```

**Behaviour:**
1. If `url` is provided, parse the GitHub URL into `repo`, `branch`, and `path` components
2. Check if the repo is already in `cache/` — if so, widen sparse checkout; if not, `git clone --filter=blob:none --sparse` and set narrow cone
3. If `name` is provided instead, look in `registry/` first, then `cache/<source>/`
4. Copy the skill into `registry/` and update `registry.json` with origin metadata
5. Copy the skill into the project's `.agents/skills/`
6. Update `workspace.json` with full provenance (repo, branch, path, pinned hash)

**URL Parsing:** Handles GitHub `/tree/<branch>/<path>` format:
```
https://github.com/google/skills/tree/main/skills/cloud/firebase-basics
         └── repo ──────────┘      └branch┘ └───── path ─────────────┘
```

### 4.4 `scripts/install.sh`

**Purpose:** Materialize all skills listed in `workspace.json` from the registry (or from origin URLs on a fresh machine).

```
Input:  {"project": "/path/to/project"}
Output: {
  "status": "installed",
  "skills": [
    {"name": "distillery", "status": "up-to-date"},
    {"name": "prompt-engineering", "status": "installed", "source": "registry"},
    {"name": "firebase-basics", "status": "fetched", "source": "origin"}
  ],
  "total": 3
}
```

**Behaviour:**
1. Read `workspace.json` from `.agents/skills/skill-manager-workspace/`
2. For each skill, try registry first; if missing, use `origin` URL to fetch via sparse checkout
3. Copy into project's `.agents/skills/<skill-name>/`
4. Report per-skill status (up-to-date, installed from registry, fetched from origin)

### 4.5 `scripts/push.sh`

**Purpose:** Copy modified skills from project back to registry, detect forks, and optionally push to GitHub.

```
Input:  {"project": "/path/to/project", "skills": ["distillery"], "remote": false}
Output: {
  "status": "pushed",
  "skills": [
    {"name": "distillery", "status": "updated", "filesChanged": 2},
    {"name": "firebase-basics", "status": "forked", "filesChanged": 1, "previousType": "imported"}
  ],
  "committed": true,
  "commitHash": "abc123...",
  "remotePushed": false
}
```

**Behaviour:**
1. For each specified skill (or all if not specified), compare project's copy with registry copy
2. Copy changed files from project → registry
3. **Fork detection:** If an `imported` skill has been modified, flip its type to `forked` in both `registry.json` and `workspace.json`, recording the fork-point hash
4. `git add` and `git commit` in registry with auto-generated message
5. If `remote: true`, `git push` to GitHub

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

**Purpose:** Show installed skills with version, type, and sync status.

```
Input:  {"project": "/path/to/project"}
Output: {
  "skills": [
    {
      "name": "distillery",
      "type": "authored",
      "syncStatus": "modified-locally"
    },
    {
      "name": "prompt-engineering",
      "type": "imported",
      "syncStatus": "up-to-date",
      "trustTier": 1,
      "updateAvailable": true
    },
    {
      "name": "firebase-basics",
      "type": "forked",
      "syncStatus": "up-to-date",
      "trustTier": 3,
      "upstreamDiverged": true
    }
  ]
}
```

**Behaviour:**
1. Read `workspace.json` and compare with registry state
2. For imported/forked skills, compare hashes with latest in cache
3. Compute sync status: `up-to-date`, `modified-locally`, `registry-ahead`, `diverged`

### 4.8 `scripts/refresh.sh`

**Purpose:** Update (or initially clone) remote repo caches using sparse checkout.

```
Input:  {"remote": "all"}
Output: {
  "refreshed": [
    {"name": "antigravity-skillrepo", "status": "updated", "newSkills": 3, "searchable": true},
    {"name": "google-skills", "status": "cloned", "totalSkills": 15, "searchable": true}
  ]
}
```

**Behaviour:**
1. Read `config.json` for tracked remotes
2. For each remote:
   - If not yet cached: `git clone --filter=blob:none --sparse <url> <cache-path>`
   - If `searchable: true`: set sparse cone to entire `skillsPath/` directory
   - If already cached: `git -C <cache-path> fetch origin && git checkout`
3. Report results including skill count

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
│   ├── add.sh                    ← add skill (from remote or URL)
│   ├── install.sh                ← materialize skills from workspace.json
│   ├── push.sh                   ← project edits → registry (fork detection)
│   ├── pull.sh                   ← registry → project
│   ├── status.sh                 ← show sync/fork status
│   ├── refresh.sh                ← update remote caches (sparse)
│   ├── add-remote.sh             ← register a trusted remote repo
│   └── update.sh                 ← apply updates (Phase 2)
├── references/
│   ├── registry-format.md        ← registry.json + workspace.json spec
│   └── trust-tiers.md            ← tier enforcement rules
└── lib/
    └── common.sh                 ← shared functions (JSON, URL parsing, error handling)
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
Remote Repo               Cache (sparse)           Registry              Project
   │                        │                         │                     │
   │──── refresh ──────────►│                         │                     │
   │                        │                         │                     │
   │                        │──── update (tier) ─────►│                     │
   │                        │                         │                     │
   │                        │                         │──── install ───────►│
```

### 6.3 Forked Skills (Diverged from upstream)

```
Remote Repo               Cache (sparse)           Registry              Project
   │                        │                         │                     │
   │──── refresh ──────────►│                         │                     │
   │                        │                         │                     │
   │                  "upstream moved"                │                     │
   │                  "show diff to user"             │                     │
   │                        │                         │                     │
   │                        │     user decides:       │                     │
   │                        │     merge / ignore      │                     │
   │                        │                         │◄── push (edits) ───│
   │                        │                         │   type: forked      │
```

### 6.4 Cross-Machine via GitHub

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
| D9 | Global home at `~/.gemini/skill-library/` | Inside the `~/.gemini/` directory tree, which is always within the AI agent's sandbox permissions. Override via `SKILL_MANAGER_HOME` env var. |
| D10 | Repo-local `workspace.json` | Replaces bare `skills.json` list. Carries full provenance (origin repo, branch, path, hash) so `skill install` works on a fresh machine with no pre-configured library. |
| D11 | Sparse checkout for cache | `--filter=blob:none --sparse` minimises disk usage. Trusted repos get wide cones (searchable). One-off imports get narrow cones. Same repo never cloned twice. |
| D12 | Three skill types (authored/imported/forked) | `push.sh` auto-detects when an imported skill is modified and transitions it to `forked`, preserving the fork-point hash for future upstream merge decisions. |
| D13 | Deep GitHub URL parsing in `add.sh` | Accepts `https://github.com/org/repo/tree/branch/path` format, decomposes into repo + branch + path. Enables paste-a-link workflow for one-off skill imports. |
