# Skill Manager: Product Requirements Document (Draft)

This document serves as a consolidated list of the requirements we've gathered so far for the Skill Manager system. 

## Guiding Principle: The Agent-First Philosophy
A core tenet of this system is that **skills are natural language instructions, not compiled code.** We explicitly avoid applying rigid, traditional Software Engineering (SWE) package-manager paradigms—such as strict semantic version constraints, deep nested dependency trees, or strict file-system namespacing.

Because the "execution engine" is an intelligent LLM, dependency management should be loose and semantic. If an agent lacks a required capability or context, it is intelligent enough to parse the requirement and ask the user for it. The system prioritizes simplicity, rapid evolution, and plain-text readability over rigid programmatic execution chains.

## 1. Core Workflow Requirements
* **Skill Selection & Curation:** Users must be able to define a specific, curated set of AI skills required for a given project.
* **Agent-First Dependencies:** Skills are natural language instructions, not code. Therefore, dependency management should be loose. If Skill A requires Skill B, it should simply state so in its prompt. The system does not need strict version resolution; agents are intelligent enough to determine if they lack a required capability and ask the user.
* **Skill Evolution:** Skills should evolve with experience. As new knowledge is gained, the user should be able to update an authored skill and have those updates committed and replicated to any project that uses that skill.
* **Collision Handling:** Because AI agents often expect skills in a flat `.agents/skills` directory, sub-directory namespacing (e.g., `@google/skill`) is not supported. If a naming collision occurs between two remote skills, the user must explicitly choose one or rename it.

## 2. Configuration Requirements
* **Declarative Configuration:** Project dependencies must be defined in a human-readable configuration file (e.g., `skills.json`).
* **Deterministic Locking:** External/consumed skills should be locked to specific Git commit hashes (e.g., via `skills.lock`) to guarantee reproducible text prompts. Local/authored skills bypass this lock to support rapid evolution.

## 3. Remote / Third-Party Skill Requirements
* **Remote Repositories & Search:** Skills will often be sourced from massive mono-repos (e.g., Antigravity's skillrepo). It must be possible to curate a list of these repositories and search them for specific skills to meet a user's needs.
* **Background Caching:** To support fast searching and avoid complex remote sparse-fetching, the system should maintain a local background cache or library of these remote repositories. Selected skills can then be copied out of this cache into the local project.
* **Trust & Security Tiers:** The system must mitigate supply-chain risks when updating external skills:
  * **Tier 1:** Auto-update trusted repositories.
  * **Tier 2:** Notify the user of updates, but require a manual command to apply.
  * **Tier 3:** Mandate a Git diff review and explicit human approval before an untrusted skill can be updated.

## 4. Local Authoring & Synchronization Requirements
* **Bidirectional Propagation:** Edits made to an authored/forked skill inside a project must transparently propagate back to the local master registry, ensuring updates are available to other projects.
* **Environment Portability:** The configuration and its lockfile must be committable to version control, allowing any developer (or CI system) to run an "install" command and instantly replicate the exact skill environment on a new machine.
* **Sandbox Compatibility:** The system must provision skills in a way that respects strict AI agent security sandboxes. All skill files must exist as physical files within the project's authorized `.agents/skills/` directory boundary, avoiding reliance on standard symlinks which are often blocked.
* **Automated Synchronization:** The propagation of file changes between the master registry and active project workspaces must occur seamlessly and automatically, without requiring manual synchronization commands from the user.

## Open Discussion Points
> [!NOTE]
> * Are there specific CLI commands you want to prioritize (e.g., `add`, `update`, `link`)?
> * Do we need a mechanism to gracefully handle file-sync conflicts if a local skill is modified simultaneously in two different projects?
> * Should the MCP server *only* act as the background sync daemon, or should it also expose tools to the agent to manage the skills (e.g., allowing the agent itself to call `update_skill` via MCP)?
