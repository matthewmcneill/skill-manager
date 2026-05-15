---
name: skill-manager-wo4
description: Handoff instructions for Work Order 4 — SKILL.md Authoring & Integration Testing
---

# WO4: SKILL.md & Integration

## Role Definition

You are an expert senior software engineer and execution-focused worker agent. You are NOT the Principal Architect. Do not make high-level architectural decisions, do not branch, and do not plan. Your task is strictly limited to executing the checklist below.

## Objective

Author the SKILL.md that teaches AI agents how to use the skill-manager, create the reference documentation, and verify end-to-end self-bootstrapping.

## Context

Read the full design document for architectural context: `docs/design.md` (sections 4, 5, and 6 are most relevant).

**Prerequisite:** WO1, WO2, and WO3 must all be complete. All scripts must exist and work.

Also read the existing skills in `.agents/skills/` (particularly `skill-creator/SKILL.md` and `systematic-debugging/SKILL.md`) to understand the established skill writing conventions and progressive disclosure patterns.

## Strict Boundary Box

- **DO** create: `SKILL.md`, `references/registry-format.md`, `references/trust-tiers.md`
- **DO** test end-to-end workflows using the existing scripts
- **DO NOT** modify any scripts unless you find a bug during integration testing
- **DO NOT** implement trust tier enforcement logic (just document the spec)
- **DO** follow the established SKILL.md conventions (YAML frontmatter, progressive disclosure)

## Line-Item Instructions

### 1. Author `SKILL.md`

- [ ] YAML frontmatter with `name: skill-manager` and a comprehensive `description` field
- [ ] The description must trigger when users ask about: finding skills, adding skills, managing skill libraries, searching for capabilities, updating skills, or syncing skills across projects
- [ ] Keep the body under 300 lines — use progressive disclosure
- [ ] Include a **Command Reference** section listing each script as a "verb":
  - `init` — Bootstrap the global skill-manager home
  - `search` — Search for skills by keyword
  - `add` — Add a skill to the current project
  - `install` — Materialize all skills from registry into project
  - `push` — Push project edits back to the registry
  - `pull` — Pull registry updates into the project
  - `status` — Show installed skills and sync status
  - `refresh` — Update remote repository caches
- [ ] For each verb, document:
  - When to use it
  - The JSON input format
  - The JSON output format (abbreviated — point to references for full spec)
  - Example invocation: `run_command` with the script path and JSON argument
- [ ] Include a **Common Workflows** section with agent-oriented guidance:
  - "User wants to find a skill" → refresh (if needed) → search → show results
  - "User wants to add a skill" → search → add → verify with status
  - "User has edited a skill" → push → confirm commit
  - "User is setting up a new project" → install → verify
- [ ] Include a **First-Time Setup** section:
  - How to detect if `~/.gemini/skill-library/` exists
  - Running `init.sh` if not
  - Adding remote repos to `config.json`
- [ ] Include an **Error Handling** section:
  - All scripts return JSON errors to stderr
  - Common errors and what to do about them

### 2. Create `references/registry-format.md`

- [ ] Detailed spec for `config.json` schema (all fields, types, defaults)
- [ ] Detailed spec for `registry.json` schema (all fields, types, examples)
- [ ] Detailed spec for project-side `workspace.json` schema
- [ ] Include example files for each

### 3. Create `references/trust-tiers.md`

- [ ] Document the three-tier trust system from requirements.md §3.3
- [ ] Explain how each tier maps to `update.sh` behaviour (to be implemented in Phase 2)
- [ ] Document how trust tiers are stored in `registry.json`
- [ ] Note: this is a specification document, not an implementation. The `update.sh` script is Phase 2.

### 4. Self-Bootstrapping Verification

This is the critical test: the skill-manager must be able to manage itself.

- [ ] Run `init.sh` to bootstrap `~/.gemini/skill-library/`
- [ ] Manually copy the `skill-manager/` skill directory into the registry:
  ```bash
  cp -R .agents/skills/skill-manager ~/.gemini/skill-library/registry/skill-manager
  ```
- [ ] Update `registry.json` to register it as an authored skill
- [ ] Create a fresh test project directory
- [ ] Create a `workspace.json` listing `["skill-manager"]`
- [ ] Run `install.sh` to materialize the skill into the test project
- [ ] Verify the skill appears in the test project's `.agents/skills/skill-manager/`
- [ ] Modify the SKILL.md in the test project (e.g., add a comment)
- [ ] Run `push.sh` to push the change back to registry
- [ ] Verify the registry copy is updated and a git commit was created

### 5. End-to-End Agent Simulation

Simulate the agent workflow manually (or describe it for the user to test with a real agent):

- [ ] "What skills are available?" → `refresh.sh` → `search.sh '{"query": ""}'`
- [ ] "Add the distillery skill" → `add.sh '{"name": "distillery", "project": "..."}'`
- [ ] "What skills do I have?" → `status.sh '{"project": "..."}'`
- [ ] "Push my changes" → `push.sh '{"project": "..."}'`

## Verification Requirement

Before distilling or committing, you MUST ask the user if they are happy with the implementation. Only after approval should you invoke the `@distillery` skill to package the state and drop control.
