---
name: skill-manager
description: Manage, version, and sync AI skills across projects. Use this skill to find new capabilities, add skills to your project, sync edits back to your library, and share skills between different workspace contexts. Trigger this skill whenever the user mentions finding skills, searching for skills, adding skills from GitHub, installing skills, managing their skill library, syncing or pushing skill changes, checking skill status, setting up a new project's skills, or importing capabilities from external repositories. Also use when the user pastes a GitHub URL to a skill directory.
---

# Skill Manager

The `skill-manager` is a "Skill-as-Toolbox" that allows you to declaratively manage AI skills. Skills are physical copies of instruction sets located in `.agents/skills/`.

## First-Time Setup

Before using the manager, ensure the global library is initialized:

1. **Detect Home:** Check if `~/.gemini/skill-library/` exists.
2. **Initialize:** If missing, run `init`.
3. **Add Remotes:** Add trusted repositories (e.g., `https://github.com/antigravity/skillrepo.git`).

## Command Reference

All commands are shell scripts that accept a single JSON argument and return a JSON response.

### `init` — Bootstrap Library
Initializes the global `~/.gemini/skill-library/` structure.
- **When to use:** First time setup or to reset the library.
- **Input:** `{"force": boolean}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/init.sh \'{}\'')`
- **Output:** `{"status": "initialized", "home": "...", "version": "..."}`

### `search` — Find Skills
Search cached remote repos and the local registry.
- **When to use:** When the user asks for a capability you don't have.
- **Input:** `{"query": "string", "remote": "all"|"local"|"<name>", "limit": 20}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/search.sh \'{"query": "distillery"}\'')`
- **Output:** `{"results": [{"name": "...", "description": "...", "source": "..."}]}`

### `add` — Add to Project
Adds a skill to the current project from registry, cache, or URL.
- **When to use:** To install a new skill found via search or a direct link.
- **Input:** `{"name": "string", "url": "string", "project": "string", "force": boolean}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/add.sh \'{"name": "distillery", "project": "."}\'')`
- **Output:** `{"status": "added", "name": "distillery", "installedTo": "...", "hash": "..."}`

### `install` — Materialize Skills
Installs all skills listed in `workspace.json`.
- **When to use:** Setting up a fresh project clone.
- **Input:** `{"project": "string"}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/install.sh \'{"project": "."}\'')`
- **Output:** `{"status": "installed", "skills": [...], "total": 3}`

### `push` — Sync to Registry
Copies project-local edits back to the global registry. Detects if an imported skill has become a "fork".
- **When to use:** After you have improved or modified a skill's instructions.
- **Input:** `{"project": "string", "skills": ["string"], "remote": boolean}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/push.sh \'{"project": ".", "remote": true}\'')`
- **Output:** `{"status": "pushed", "skills": [...], "committed": true, "commitHash": "..."}`

### `pull` — Sync from Registry
Copies updates from the global registry into the current project.
- **When to use:** To get the latest version of your authored skills into a project.
- **Input:** `{"project": "string", "skills": ["string"]}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/pull.sh \'{"project": "."}\'')`
- **Output:** `{"status": "pulled", "skills": [...]}`

### `status` — Check Sync State
Shows sync status, fork status, and versions for all installed skills.
- **When to use:** To see what skills are modified or need updating.
- **Input:** `{"project": "string"}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/status.sh \'{"project": "."}\'')`
- **Output:** `{"skills": {"distillery": {"status": "diverged", "type": "forked"}}}`

### `refresh` — Update Caches
Updates sparse clones of remote repositories.
- **When to use:** Before searching to ensure you have the latest catalog.
- **Input:** `{"remote": "all"|"<name>"}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/refresh.sh \'{"remote": "all"}\'')`
- **Output:** `{"status": "refreshed", "remotes": [...]}`

### `add-remote` — Register Trusted Repo
Registers a remote repository for searching and importing skills.
- **When to use:** To add a trusted skill source (GitHub repo) to your library.
- **Input:** `{"name": "string", "url": "string", "trustTier": 1|2|3, "skillsPath": "skills/", "refresh": boolean}`
- **Example:** `run_command('.agents/skills/skill-manager/scripts/add-remote.sh \'{"name": "my-skills", "url": "https://github.com/org/skills.git", "refresh": true}\'')`
- **Output:** `{"status": "added", "name": "my-skills", "url": "..."}`

## Common Workflows

### Finding and Adding a Skill
1. `refresh` (optional)
2. `search {"query": "..."}`
3. `add {"name": "...", "project": "."}`
4. Verify with `status`

### Adding a Skill from a GitHub URL
1. `add {"url": "https://github.com/...", "project": "."}`
2. The manager will cache the repo, extract the skill, and register it.

### Improving an Authored Skill
1. Edit the `SKILL.md` in `.agents/skills/<name>/`.
2. Test the new instructions.
3. `push {"project": ".", "skills": ["<name>"]}` to save to your library.

### Setting Up on a New Machine
1. `init`
2. `install {"project": "."}` (reads `workspace.json` and fetches all required skills)

### Checking for Upstream Changes on Forked Skills
1. `refresh`
2. `status`
3. Review diverged skills and decide whether to `pull` (overwrite) or keep your fork.

## Error Handling

All scripts return JSON errors to `stderr` and human-readable hints.
- **Invalid JSON:** Ensure arguments are properly escaped for the shell.
- **Missing Path:** Always provide an absolute path for `"project"` or use `.` for the current directory.
- **Registry Not Found:** Run `init` if the global library is missing.

## Further Reading
- [Registry & Workspace Formats](references/registry-format.md)
- [Trust Tiers Specification](references/trust-tiers.md)
