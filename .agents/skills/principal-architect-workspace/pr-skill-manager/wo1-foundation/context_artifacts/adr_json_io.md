# ADR: JSON I/O Design

## Context
The Skill Manager architecture (Skill-as-Toolbox) requires all scripts to accept and return JSON to ensure compatibility with future MCP upgrades and to provide a structured interface for agents.

## Decision
Implemented `json_response` and `json_error` in `common.sh`.

## Rationale
- **Helper Functions**: By abstracting `jq` calls into helpers, scripts remain readable and consistent.
- **Error Consistency**: `json_error` ensures that all failures are reported to `stderr` with a `message` and a `hint`, matching the expected contract in `docs/design.md`.
- **Zsh Associative Arrays**: Used zsh associative arrays in `json_response` to dynamically build `jq` arguments, allowing scripts to pass arbitrary key-value pairs easily.

## Consequences
- All scripts must source `common.sh` and use these helpers for any external-facing communication.
