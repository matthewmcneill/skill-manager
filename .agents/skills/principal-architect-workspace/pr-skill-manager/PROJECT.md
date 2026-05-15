# Project: Skill Manager

> **Branch:** `pr-skill-manager`  
> **Design Doc:** [docs/design.md](../../../../docs/design.md)  
> **Requirements:** [docs/requirements.md](../../../../docs/requirements.md)

## Objective

Build a portable Skill Manager as a self-dogfooding skill-as-toolbox — a SKILL.md with shell scripts (JSON I/O) that agents invoke directly to curate, version, and propagate AI skills across projects.

## Architecture Summary

- **Skill-as-Toolbox:** SKILL.md acts as MCP-equivalent tool catalog; shell scripts mimic MCP tools with JSON in/out.
- **Global Registry:** `~/.gemini/skill-library/registry/` — Git repo of all owned/imported skills, pushable to GitHub.
- **Remote Cache:** `~/.gemini/skill-library/cache/` — shallow clones of tracked remote repos.
- **Project Workspace:** `.agents/skills/` — physical copies materialized from registry.
- **No daemon, no submodules, no MCP server** in MVP. MCP is a future optimization.

## Work Order Ledger

| Status | WO | Title | Scope | Branch |
|---|---|---|---|---|
| [x] | [WO1](wo1-foundation/WORKORDER.md) | Foundation & Registry | `init.sh`, `config.json`, `registry.json`, `lib/common.sh` | `pr-skill-manager-wo1-foundation` |
| [x] | [WO2](wo2-core-ops/WORKORDER.md) | Core Skill Operations | `add.sh`, `install.sh`, `push.sh`, `pull.sh`, `status.sh` | `pr-skill-manager-wo2-core-ops` |
| [x] | [WO3](wo3-remote-cache/WORKORDER.md) | Remote Cache & Search | `add-remote.sh`, `refresh.sh`, `search.sh`, remote cloning | `pr-skill-manager-wo3-remote-cache` |
| [x] | [WO4](wo4-skill-integration/WORKORDER.md) | SKILL.md & Integration | SKILL.md authoring, end-to-end testing, self-bootstrap | `pr-skill-manager-wo4-skill-integration` |
| [x] | [WO5](wo5-remove/WORKORDER.md) | Remove & Uninstall | `remove.sh`, SKILL.md update, manifest sync | `pr-skill-manager-wo5-remove` |

### Dependency Graph

```
WO1 (Foundation)
 ├──► WO2 (Core Ops)
 ├──► WO3 (Remote Cache)
 └──► WO2 + WO3 ──► WO4 (SKILL.md & Integration)
                    └──► WO5 (Remove & Uninstall)
```

WO2 and WO3 are independent of each other (both depend only on WO1). WO4 depends on both WO2 and WO3.

> [!NOTE]
> WO2 and WO3 touch different files and could be parallelised without merge conflicts. However, given this is a greenfield project with a shared `lib/common.sh`, serialising is safer for the MVP.

## Concurrency Analysis

| WO Pair | File Overlap | Recommendation |
|---|---|---|
| WO2 ↔ WO3 | `lib/common.sh` (shared utilities) | Serialize (WO2 first) — WO2 will stabilize common.sh patterns |
| WO4 ↔ anything | Depends on all prior WOs | Must run last |
