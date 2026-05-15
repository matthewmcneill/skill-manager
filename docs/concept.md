# System Specification: Portable AI Skill Manager & MCP Server

**Target Audience:** Coding Agent / AI Assistant  
**Project Goal:** Build a lightweight CLI tool and/or Model Context Protocol (MCP) server that curates, manages, and updates AI skills sourced from specific subdirectories of large external GitHub monorepos, without polluting the local workspace or LLM context.

---

### 1. Project Overview
The tool will initialize inside a local `.agents` directory within a user's project. It will act as a package manager for AI skills, allowing users to selectively pull specific folders from massive repositories (e.g., Anthropic or Google skill repos), keep them up-to-date, and guarantee portability across different machines. 

### 2. Core Architecture & Configuration
The system relies on a declarative configuration file and a deterministic lockfile, mimicking standard package managers (like `npm` or `cargo`).

* **`.agents/skills.json`:** The human-editable configuration file. It dictates the source repository, the specific sub-folder path of the desired skill, and the assigned Trust Tier.
* **`.agents/skills.lock`:** The machine-generated lockfile. It records the exact Git commit hash downloaded for every skill. This guarantees that when the repository is cloned on a new machine, the exact same stable versions of the skills are restored.
* **`.agents/skills/`:** The local directory where the curated tool scripts and prompts are physically stored and exposed to the AI assistant.

### 3. Underlying Git Mechanics
The tool must abstract the underlying Git complexity from the user. Under the hood, it should utilize the following Git features to manage the `.agents/skills/` directory:

* **Git Submodules (`--no-checkout`):** To link the external repositories without immediately downloading their entire contents.
* **Git Sparse-Checkout (`--cone`):** To restrict the working directory to only the specific skill folders defined in `skills.json`.

### 4. Update Management & Trust Tiers
Because AI skills are executable prompts or scripts, the tool must mitigate supply-chain risks. It will accomplish this by pinging the GitHub API (or running a background `git fetch`) to compare the remote `main` branch against the local `skills.lock` hashes. 

When a mismatch is detected, the update behavior is dictated by a three-tiered trust system defined in `skills.json`:

* **Tier 1: Fully Trusted (Auto-Update)**
  * **Scope:** Official, highly trusted maintainers.
  * **Behavior:** Automatically bumps the hash in the lockfile and pulls the latest changes. 
* **Tier 2: Verified Community (Notify & Prompt)**
  * **Scope:** Known community developers.
  * **Behavior:** Pins to a specific hash. When an update is detected, it notifies the user (or the AI assistant via MCP) but requires an explicit command (e.g., `skill-cli update <name>`) to apply.
* **Tier 3: Untrusted / Experimental (Manual Diff Review)**
  * **Scope:** Unverified external repositories.
  * **Behavior:** Pins to a specific hash. Updating requires generating a strict diff summary of the code changes and mandates explicit human approval before the lockfile is bumped.

### 5. Implementation Directives for the Coding Agent
To begin development, please execute the following phases:

1. **Scaffold the CLI / MCP Server:** Initialize the project framework (e.g., Node.js/TypeScript or Python) that can parse command-line arguments (init, add, update, sync) and act as an MCP server.
2. **Implement the Configuration Parser:** Create the logic to generate, read, and validate `skills.json` and `skills.lock`.
3. **Build the Git Wrapper:** Write the internal functions that execute the `git submodule add --no-checkout` and `git sparse-checkout set` commands based on the JSON configuration.
4. **Develop the Update Engine:** Implement the logic to check for remote hash changes and enforce the Trust Tier rules before modifying the lockfile.