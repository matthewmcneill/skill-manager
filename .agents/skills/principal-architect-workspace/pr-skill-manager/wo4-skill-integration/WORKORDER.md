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

- [x] YAML frontmatter with `name: skill-manager` and a comprehensive `description` field
- [x] The description must trigger when users ask about: finding skills, adding skills, managing skill libraries, searching for capabilities, updating skills, or syncing skills across projects
- [x] Keep the body under 300 lines — use progressive disclosure
- [x] Include a **Command Reference** section listing each script as a "verb"
- [x] For each verb, document: When to use it, JSON input/output, and Example invocation
- [x] Include a **Common Workflows** section with agent-oriented guidance
- [x] Include a **First-Time Setup** section
- [x] Include an **Error Handling** section

### 2. Create `references/registry-format.md`

- [x] Detailed spec for `config.json` schema
- [x] Detailed spec for `registry.json` schema
- [x] Detailed spec for project-side `workspace.json` schema
- [x] Include example files for each

### 3. Create `references/trust-tiers.md`

- [x] Document the three-tier trust system from requirements.md §3.3
- [x] Explain how each tier maps to `update.sh` behaviour
- [x] Document how trust tiers are stored in `registry.json`

### 4. Self-Bootstrapping Verification

- [x] Run `init.sh` to bootstrap `~/.gemini/skill-library/`
- [x] Manually copy the `skill-manager/` skill directory into the registry
- [x] Update `registry.json` to register it as an authored skill
- [x] Create a fresh test project directory
- [x] Create a `workspace.json` listing `["skill-manager"]`
- [x] Run `install.sh` to materialize the skill into the test project
- [x] Verify the skill appears in the test project's `.agents/skills/skill-manager/`
- [x] Modify the SKILL.md in the test project
- [x] Run `push.sh` to push the change back to registry
- [x] Verify the registry copy is updated and a git commit was created

### 5. End-to-End Agent Simulation

- [x] "What skills are available?" → `refresh.sh` → `search.sh '{"query": ""}'`
- [x] "Add the distillery skill" → `add.sh '{"name": "distillery", "project": "..."}'`
- [x] "What skills do I have?" → `status.sh '{"project": "..."}'`
- [x] "Push my changes" → `push.sh '{"project": "..."}'`

## Final Status: 2026-05-15

**Work Order 4 is COMPLETE.**

All deliverables have been met. The system is fully self-bootstrapped. A critical bug in `add.sh` regarding non-standard `skillsPath` was identified and fixed during integration testing. The `SKILL.md` and reference documents provide a clear path for future agents to use the system.

Implementation validated and distilled.
