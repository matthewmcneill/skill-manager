# ADR: Skill-as-Toolbox Architecture

## Decision
Build the skill manager as a skill itself (SKILL.md + shell scripts with JSON I/O) rather than an MCP server, daemon, or npm package.

## Context
Three architectural options were evaluated:
- **Option A**: Git-native/submodule-based — high control, high complexity
- **Option B**: Virtualized/registry-based — the chosen path
- **Option C**: File-system sync/daemon-based — high automation, too much magic

## Why This Path
1. **No daemon, no server** — shell scripts are universally available and require zero infrastructure
2. **JSON I/O contracts** — each script accepts JSON via `$1` and returns JSON to stdout, making them MCP-compatible for future wrapping
3. **Three-tier skill model**: `authored` (local-first), `imported` (upstream-mirrored), `forked` (local modifications to imported)
4. **Sparse checkout cache** — trusted repos get wide-cone checkout (searchable), one-off imports get narrow-cone (minimal footprint)
5. **Fork detection** — `push.sh` auto-detects when an imported skill has local changes, transitions to `forked` type with `forkedFromHash` recorded

## Trade-offs Accepted
- No live file-watching (manual push/pull required)
- No automatic conflict resolution on forked skills (future Phase 2)
- Trust tier enforcement is spec-only (no `update.sh` yet)
