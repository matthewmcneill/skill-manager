# Skill Manager

A self-dogfooding **Skill-as-Toolbox** for managing, versioning, and syncing AI skills across projects.

## What is this?

The Skill Manager is an AI skill that manages other AI skills. It provides shell scripts with JSON I/O contracts that agents invoke via `run_command` to:

- **Search** for skills across trusted remote repositories
- **Add** skills from GitHub URLs or cached repos
- **Install** all project skills from a portable `workspace.json`
- **Push/Pull** edits between projects and a central registry
- **Track provenance** — authored, imported, or forked from upstream

## Architecture

```
~/.gemini/skill-library/          ← Global library (your machine)
├── config.json                   ← Tracked remote repos
├── registry/                     ← Git repo → pushable to GitHub
│   ├── registry.json             ← Origin + fork tracking
│   └── <skill-name>/             ← Skill contents
└── cache/                        ← Sparse clones of remote repos

<project>/.agents/skills/         ← Project-local (committed to repo)
├── skill-manager/                ← This skill
├── skill-manager-workspace/
│   └── workspace.json            ← Library pointer + full provenance
└── <other-skills>/               ← Physical copies from registry
```

## Quick Start

```bash
# 1. Initialize the global library
.agents/skills/skill-manager/scripts/init.sh '{}'

# 2. Add a trusted remote
.agents/skills/skill-manager/scripts/add-remote.sh '{"name": "my-skills", "url": "https://github.com/org/skills.git"}'

# 3. Refresh and search
.agents/skills/skill-manager/scripts/refresh.sh '{"remote": "all"}'
.agents/skills/skill-manager/scripts/search.sh '{"query": "debugging"}'

# 4. Add a skill to your project
.agents/skills/skill-manager/scripts/add.sh '{"name": "systematic-debugging", "project": "."}'
```

## Commands

| Command | Purpose |
|---|---|
| `init` | Bootstrap `~/.gemini/skill-library/` |
| `search` | Find skills by keyword |
| `add` | Add skill from registry, cache, or GitHub URL |
| `install` | Materialize all skills from `workspace.json` |
| `push` | Project edits → registry (with fork detection) |
| `pull` | Registry → project |
| `status` | Show sync/fork status |
| `refresh` | Update remote caches (sparse checkout) |
| `add-remote` | Register a trusted remote repo |

## Key Features

- **Sparse checkout cache** — trusted repos get wide cones (searchable), one-off URL imports get narrow cones
- **Fork detection** — `push` auto-detects when an imported skill is modified, transitions to `forked` type
- **Deep GitHub URLs** — paste `https://github.com/org/repo/tree/branch/path` to import a single skill
- **Portable provenance** — `workspace.json` carries full origin metadata; `skill install` works on a fresh machine
- **Location-agnostic** — works installed globally (`~/.gemini/antigravity/skills/`) or repo-locally (`.agents/skills/`)

## Documentation

- [Design Document](docs/design.md) — Full architecture, data model, and script contracts
- [Requirements](docs/requirements.md) — Original requirements specification
- [Concept](docs/concept.md) — Initial concept document
- [Registry Format](/.agents/skills/skill-manager/references/registry-format.md) — JSON schemas for config, registry, and workspace files
- [Trust Tiers](/.agents/skills/skill-manager/references/trust-tiers.md) — Tier 1/2/3 specification

## Dependencies

- `jq` — JSON parsing (`brew install jq`)
- `git` — Version control and sparse checkout
- `zsh` — Shell runtime (macOS default)
