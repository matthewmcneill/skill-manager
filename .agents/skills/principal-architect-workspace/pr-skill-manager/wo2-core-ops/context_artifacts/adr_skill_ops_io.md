# Architecture Decision Record: Skill Operations I/O

## Decision: Structured JSON for all Shell Scripts

We have formalized the requirement for all skill manager scripts to use structured JSON for both input and output.

### Rationale
- **MCP Compatibility**: Using JSON I/O ensures a straightforward upgrade path to an MCP server in Phase 3 without rewriting core logic.
- **Agent Interoperability**: AI agents excel at generating and parsing JSON, reducing the brittleness of shell-based string manipulation.
- **Atomic Operations**: Passing all arguments as a single JSON object makes commands self-contained and easier to log.

### Implementation Details
- **Input**: Scripts accept a single positional argument `$1` as a JSON string.
- **Output**: Scripts write a JSON object to `stdout`.
- **Errors**: Scripts write JSON error objects (with `error` and `hint` fields) to `stderr` and exit with non-zero codes.
- **Dependency**: `jq` is the mandatory JSON processor for all scripts.

## Decision: Flat Skill Namespace

Skills are stored in a flat namespace within `.agents/skills/`.

### Rationale
- Matches the existing convention for agent skills.
- Simplifies path resolution and directory structure.
- Namespace collisions must be handled by the user/agent renaming the skill before registration.
