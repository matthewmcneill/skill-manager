---
name: skill-manager-wo5
description: Handoff instructions for Work Order 5 — Remove & Uninstall
---

# WO5: Remove & Uninstall

## Role Definition

You are an expert senior software engineer and execution-focused worker agent. You are NOT the Principal Architect. Do not make high-level architectural decisions, do not branch, and do not plan. Your task is strictly limited to executing the checklist below.

## Objective

Implement `remove.sh` — a script to remove a skill from a project (and optionally from the global registry). Without this, the skills manifest (`skills.json`) and the actual `.agents/skills/` directory will drift out of sync when users delete skill folders manually.

## Context

Read the full design document for architectural context: `docs/design.md` (sections 3 and 4 are most relevant).

The skill is located at `.agents/skills/skill-manager/`. All scripts follow the JSON I/O pattern established in `scripts/lib/common.sh`.

**Prerequisite:** WO1-WO4 are complete. All existing scripts work.

## Strict Boundary Box

- **DO** create: `scripts/remove.sh`
- **DO** update: `SKILL.md` to document the new command
- **DO** update: `skills.json` / `workspace.json` when removing
- **DO NOT** modify any other existing scripts unless strictly necessary for the remove flow
- **DO NOT** implement trust tier enforcement
- **DO NOT** create the SKILL.md from scratch — only ADD the `remove` command entry

## Line-Item Instructions

### 1. Create `scripts/remove.sh`

- [ ] Accept JSON input:
  ```json
  {
    "name": "string",
    "project": "string",
    "global": false,
    "purge": false
  }
  ```
- [ ] Required fields: `name` and `project`
- [ ] `project` supports `.` (current directory) and `"global"` (platform-wide `~/.gemini/antigravity/custom-skills/`)
- [ ] Logic:
  1. Validate the skill exists in the project's `.agents/skills/<name>/` directory
  2. Remove the skill directory: `rm -rf <project>/.agents/skills/<name>/`
  3. Update the project's `.agents/skills.json` (or `workspace.json`) — remove the skill entry
  4. If `purge: true`, ALSO remove from the global registry (`~/.gemini/skill-library/registry/<name>/`) and update `registry.json`
  5. If `purge: true`, commit the registry change: `git -C <registry> add . && git commit -m "Remove skill <name>"`
- [ ] Return JSON response:
  ```json
  {
    "status": "removed",
    "name": "<skill-name>",
    "removedFrom": "<project-path>",
    "purged": true|false,
    "registryCommit": "<hash>|null"
  }
  ```
- [ ] Error cases:
  - Skill not found in project → `json_error` with hint
  - Attempting to remove `skill-manager` itself → warn but allow with `{"force": true}`
  - Missing project path → `json_error`

### 2. Update `SKILL.md` — Add `remove` Command

- [ ] Add a `remove` entry to the Command Reference section, following the existing pattern:
  ```markdown
  ### `remove` — Remove a Skill
  Removes a skill from the current project. Optionally purges it from the global registry.
  - **When to use:** When the user wants to uninstall or remove a skill they no longer need.
  - **Input:** `{"name": "string", "project": "string", "purge": boolean}`
  - **Output:** `{"status": "removed", "name": "...", "removedFrom": "...", "purged": false}`
  - **Example:** `run_command('<SKILL_DIR>/scripts/remove.sh \'{"name": "old-skill", "project": "."}\'')`
  ```
- [ ] Add a workflow to the "Common Workflows" section:
  ```markdown
  ### Removing a Skill
  1. `remove {"name": "...", "project": "."}`
  2. To also remove from your global library: `remove {"name": "...", "project": ".", "purge": true}`
  ```

### 3. Update SKILL.md Description

- [ ] Add remove/uninstall trigger words to the `description` field in YAML frontmatter. Append to the existing description:
  ```
  Also trigger when the user wants to remove, uninstall, or delete a skill from their project.
  ```

### 4. Verification

- [ ] Test removing a skill from a project:
  1. Set up a test project with a dummy skill
  2. Run `remove.sh '{"name": "dummy", "project": "<test-project>"}'`
  3. Verify the skill directory is gone
  4. Verify the manifest (`skills.json` or `workspace.json`) no longer lists it
- [ ] Test with `purge: true`:
  1. Add a skill to the registry
  2. Remove with purge
  3. Verify it's gone from both project and registry
  4. Verify a git commit was created in the registry
- [ ] Test error cases:
  1. Remove a skill that doesn't exist → error JSON
  2. Remove with no project path → error JSON
- [ ] Verify all JSON outputs are valid (pipe through `jq .`)

## Verification Requirement

Before distilling or committing, you MUST ask the user if they are happy with the implementation. Only after approval should you invoke the `@distillery` skill to package the state and drop control.
