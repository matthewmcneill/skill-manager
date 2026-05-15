---
name: skill-manager
description: Manage, version, and sync AI skills across projects and globally. Use this skill to find new capabilities, add skills to your project or install them platform-wide, sync edits back to your library, and share skills between different workspace contexts. Trigger this skill whenever the user mentions finding skills, searching for skills, adding skills from GitHub, installing skills, installing skills globally, managing their skill library, syncing or pushing skill changes, checking skill status, setting up a new project's skills, making a skill available everywhere, or importing capabilities from external repositories. Also use when the user pastes a GitHub URL to a skill directory, or when they want to remove, uninstall, delete, prune, or clean up skills they no longer need in their project or global library.
---

# Skill Manager

The `skill-manager` is a "Skill-as-Toolbox" that allows you to declaratively manage AI skills. Skills are physical copies of instruction sets located in `.agents/skills/`.

A **skill** is any directory containing a `SKILL.md` file. The manager discovers skills recursively, so repos with nested or flat layouts are both fully supported.

## First-Time Setup

Before using the manager, ensure the global library is initialized:

1. **Detect Home:** Check if `~/.gemini/skill-library/` exists.
2. **Initialize:** If missing, run `init`.
3. **Add Remotes:** Add trusted repositories (e.g., `https://github.com/antigravity/skillrepo.git`).

## Command Reference

All commands are shell scripts in the `scripts/` directory **relative to this SKILL.md file**. This skill may be installed globally (`~/.gemini/antigravity/skills/skill-manager/`) or locally (`.agents/skills/skill-manager/`). Determine the correct base path from this file's location, then use `<SKILL_DIR>/scripts/<command>.sh` for all invocations.

For example, if this file is at `.agents/skills/skill-manager/SKILL.md`, then scripts are at `.agents/skills/skill-manager/scripts/`.

Each script accepts a single JSON argument and returns a JSON response.

### `init` — Bootstrap Library
Initializes the global `~/.gemini/skill-library/` structure.
- **When to use:** First time setup or to reset the library.
- **Input:** `{"force": boolean}`
- **Output:** `{"status": "initialized", "home": "~/.gemini/skill-library"}`
- **Example:** `run_command('<SKILL_DIR>/scripts/init.sh \'{}\'')`

### `search` — Find Skills
Search cached remote repos and the local registry.
- **When to use:** When the user asks for a capability you don't have.
- **Input:** `{"query": "string", "remote": "all"|"local"|"<name>", "limit": 20}`
- **Output:** `{"results": [{"name": "...", "description": "...", "remote": "..."}], "total": N}`
- **Example:** `run_command('<SKILL_DIR>/scripts/search.sh \'{"query": "distillery"}\'')`

### `add` — Add to Project
Adds a skill to the current project from registry, cache, or URL.
- **When to use:** To install a new skill found via search, or when the user pastes a GitHub URL.
- **Input:** `{"name": "string", "url": "string", "project": "string", "force": boolean}`
- **Output:** `{"status": "added", "name": "...", "installedTo": "...", "hash": "..."}`
- **Example:** `run_command('<SKILL_DIR>/scripts/add.sh \'{"name": "distillery", "project": "."}\'')`

### `install` — Materialize Skills
Installs all skills listed in `.agents/skills.json`.
- **When to use:** Setting up a fresh project clone or a new machine.
- **Input:** `{"project": "string"}`
- **Output:** `{"status": "installed", "skills": [...], "total": N}`
- **Example:** `run_command('<SKILL_DIR>/scripts/install.sh \'{"project": "."}\'')`

### `push` — Sync to Registry
Copies project-local edits back to the global registry. Detects if an imported skill has become a "fork".
- **When to use:** After you have improved or modified a skill's instructions.
- **Input:** `{"project": "string", "skills": ["string"], "remote": boolean}`
- **Output:** `{"status": "pushed", "skills": [...], "committed": true, "commitHash": "..."}`
- **Example:** `run_command('<SKILL_DIR>/scripts/push.sh \'{"project": ".", "remote": true}\'')`

### `pull` — Sync from Registry
Copies updates from the global registry into the current project.
- **When to use:** To get the latest version of your authored skills into a project.
- **Input:** `{"project": "string", "skills": ["string"]}`
- **Output:** `{"status": "pulled", "skills": [...]}`
- **Example:** `run_command('<SKILL_DIR>/scripts/pull.sh \'{"project": "."}\'')`

### `status` — Check Sync State
Shows sync status, fork status, and versions for all installed skills.
- **When to use:** To see what skills are modified or need updating.
- **Input:** `{"project": "string"}`
- **Output:** `{"skills": [{"name": "...", "type": "authored|imported|forked", "syncStatus": "..."}]}`
- **Example:** `run_command('<SKILL_DIR>/scripts/status.sh \'{"project": "."}\'')`

### `remove` — Remove a Skill
Removes a skill from the current project. Optionally purges it from the global registry.
- **When to use:** When the user wants to uninstall or remove a skill they no longer need.
- **Input:** `{"name": "string", "project": "string", "purge": boolean}`
- **Output:** `{"status": "removed", "name": "...", "removedFrom": "...", "purged": false}`
- **Example:** `run_command('<SKILL_DIR>/scripts/remove.sh \'{"name": "old-skill", "project": "."}\'')`

### `refresh` — Update Caches
Updates sparse clones of remote repositories.
- **When to use:** Before searching to ensure you have the latest catalog.
- **Input:** `{"remote": "all"|"<name>"}`
- **Output:** `{"refreshed": [{"name": "...", "status": "updated|cloned"}]}`
- **Example:** `run_command('<SKILL_DIR>/scripts/refresh.sh \'{"remote": "all"}\'')`

### `add-remote` — Register Trusted Repo
Registers a remote repository for searching and importing skills. Skills are discovered recursively — any directory containing a `SKILL.md` is treated as a skill, regardless of nesting depth.
- **When to use:** To add a trusted skill source (GitHub repo) to your library.
- **Input:** `{"name": "string", "url": "string", "trustTier": 1|2|3, "skillsPath": ".", "refresh": boolean}`
  - `skillsPath` defaults to `"."` (search entire repo). Set to a subdirectory (e.g., `"skills/"`) to limit discovery scope.
- **Output:** `{"status": "added", "name": "...", "url": "..."}`
- **Example:** `run_command('<SKILL_DIR>/scripts/add-remote.sh \'{"name": "my-skills", "url": "https://github.com/org/skills.git", "refresh": true}\'')`

## Common Workflows

### Finding and Adding a Skill
1. `refresh` (optional)
2. `search {"query": "..."}`
3. `add {"name": "...", "project": "."}`
4. Verify with `status`

### Adding a Skill from a GitHub URL
1. `add {"url": "https://github.com/...", "project": "."}`
2. The manager will cache the repo, extract the skill, and register it.

### Removing a Skill
1. `remove {"name": "...", "project": "."}`
2. To also remove from your global library: `remove {"name": "...", "project": ".", "purge": true}`

### Installing a Skill Globally
Use `"project": "global"` to install a skill into the platform-wide `custom-skills/` directory (`~/.gemini/antigravity/custom-skills/`). Skills installed globally are available in **all sessions across all workspaces**.

The `"global"` keyword maps to `~/.gemini/antigravity` as the project root, with `custom-skills/` as the skill directory (instead of the usual `.agents/skills/`). This is because the Antigravity platform reads global skills from `custom-skills/` — installing there makes the skill available to every session without needing to open a specific workspace.

1. `search {"query": "..."}`
2. `add {"name": "...", "project": "global"}`
3. Verify with `status {"project": "global"}`

All commands accept `"global"` as the project value: `add`, `install`, `push`, `pull`, `status`.

### Improving an Authored Skill
1. Edit the `SKILL.md` in `.agents/skills/<name>/`.
2. Test the new instructions.
3. `push {"project": ".", "skills": ["<name>"]}` to save to your library.

### Setting Up on a New Machine
1. `init`
2. `install {"project": "."}` (reads `.agents/skills.json` and fetches all required skills)

### Checking for Upstream Changes on Forked Skills
1. `refresh`
2. `status`
3. Review diverged skills and decide whether to `pull` (overwrite) or keep your fork.

## Error Handling

All scripts return JSON errors to `stderr` and human-readable hints.
- **Invalid JSON:** Ensure arguments are properly escaped for the shell.
- **Missing Path:** Always provide an absolute path for `"project"`, use `.` for the current directory, or `"global"` for platform-wide installation.
- **Registry Not Found:** Run `init` if the global library is missing.

## Further Reading
- [Registry & Skills.json Formats](references/registry-format.md)
- [Trust Tiers Specification](references/trust-tiers.md)

