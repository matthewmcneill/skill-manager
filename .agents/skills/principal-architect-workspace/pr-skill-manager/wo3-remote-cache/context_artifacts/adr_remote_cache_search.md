# ADR: Remote Cache & Search Implementation

## Context
Implementation of Work Order 3 for the Skill Manager. The goal was to enable remote repository caching and skill search via shell scripts.

## Decisions

### 1. Shell Scripting with Zsh
Scripts were written in `zsh` as per the project convention. `common.sh` provides shared utilities for JSON handling and path resolution.

### 2. Sparse Checkout for Cache
Remote repositories are cached using `git clone --filter=blob:none --sparse`. This minimizes disk usage by only downloading the necessary Git objects. Searchable repositories have their sparse cone set to the `skillsPath` (defaulting to `skills/`).

### 3. Search Strategy
Search is performed by:
1. Scanning `cache/` and `registry/` for `SKILL.md` files.
2. Parsing YAML frontmatter for `name` and `description`.
3. Ranking results based on a scoring system:
   - Exact name match: 100
   - Substring name match: 50
   - Description match: 10
4. Results are sorted by score and name, then limited to a user-defined value (default 20).

### 4. JSON I/O
All scripts strictly adhere to a JSON-in, JSON-out contract. `jq` is used for all JSON parsing and generation to ensure robustness.

## Status
Accepted. Implementation verified with mock repositories.
