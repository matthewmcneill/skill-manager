# ADR: Skill Integration & Dogfooding

## Context
The `skill-manager` must be able to manage itself (dogfooding) to ensure its design is robust enough for general use. The architecture relies on physical file copies to satisfy agent sandbox constraints.

## Decision
1. **Self-Bootstrapping Workflow:** The `skill-manager` skill is placed in the global registry and then "installed" into project workspaces. This verifies the `registry.json` and `workspace.json` handshake.
2. **Progressive Disclosure in SKILL.md:** Detailed JSON schemas and trust-tier specs are moved to `references/` to minimize token overhead in the main agent instructions.
3. **Verb-Oriented Command Reference:** Documenting scripts as "verbs" (e.g., `init`, `search`, `push`) provides a clear mental model for agents.

## Consequences
- Agents only pay the token cost for high-level instructions unless they explicitly need to read the reference specs.
- The system is verified to work with its own structure, reducing the risk of circular dependencies or path resolution issues.
