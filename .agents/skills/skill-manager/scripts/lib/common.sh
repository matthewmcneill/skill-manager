#!/usr/bin/env zsh

# common.sh — Shared utilities for skill-manager

# Dependency check: jq
if ! command -v jq >/dev/null 2>&1; then
    echo '{"error": "jq not found", "hint": "Please install jq (e.g., brew install jq)"}' >&2
    exit 1
fi

# Path resolver
resolve_skill_manager_home() {
    echo "${SKILL_MANAGER_HOME:-$HOME/.gemini/skill-library}"
}

# JSON response helper
# Usage: json_response key1 value1 key2 value2 ...
json_response() {
    local -A data
    while [[ $# -gt 0 ]]; do
        data[$1]=$2
        shift 2
    done
    
    # Build jq arguments
    local args=()
    for k in ${(k)data}; do
        args+=("--arg" "$k" "$data[$k]")
    done
    
    jq -n "${args[@]}" '$ARGS.named'
}

# JSON response helper for pre-formed JSON
# Usage: json_response_raw '{"key": "value"}'
json_response_raw() {
    echo "$1"
}

# JSON error helper
# Usage: json_error "message" "hint"
json_error() {
    local message="$1"
    local hint="$2"
    echo "$(json_response "error" "$message" "hint" "$hint")" >&2
    exit 1
}

# Config loader
load_config() {
    local home
    home=$(resolve_skill_manager_home)
    local config_path="$home/config.json"
    
    if [[ ! -f "$config_path" ]]; then
        json_error "Config file not found" "Run scripts/init.sh first"
    fi
    
    # Export key paths/vars
    export SKILL_MANAGER_HOME="$home"
    export SKILL_REGISTRY_PATH="$home/registry"
    export SKILL_CACHE_PATH="$home/cache"
}

# Project path resolver
# Handles "global" keyword → ~/.gemini/antigravity (custom-skills/)
# All other values → standard project with .agents/skills/
resolve_project() {
    local project="$1"
    if [[ "$project" == "global" ]]; then
        export PROJECT_ROOT="$HOME/.gemini/antigravity"
        export SKILLS_DIR="$PROJECT_ROOT/skills"
        export WORKSPACE_FILE="$PROJECT_ROOT/skills.json"
    else
        export PROJECT_ROOT="$project"
        export SKILLS_DIR="$PROJECT_ROOT/.agents/skills"
        export WORKSPACE_FILE="$PROJECT_ROOT/.agents/skills.json"
    fi
}

# GitHub URL parser
# decomposes https://github.com/org/repo/tree/branch/path into repo, branch, path
parse_github_url() {
    local url="$1"
    # Remove trailing slash
    url="${url%/}"
    
    local repo branch skill_path
    
    if [[ "$url" =~ ^https://github\.com/([^/]+)/([^/]+)/tree/([^/]+)/(.*)$ ]]; then
        repo="https://github.com/${match[1]}/${match[2]}.git"
        branch="${match[3]}"
        skill_path="${match[4]}"
    elif [[ "$url" =~ ^https://github\.com/([^/]+)/([^/]+)$ ]]; then
        repo="https://github.com/${match[1]}/${match[2]}.git"
        branch="main"
        skill_path=""
    else
        return 1
    fi
    
    jq -n --arg repo "$repo" --arg branch "$branch" --arg path "$skill_path" '{repo: $repo, branch: $branch, path: $path}'
}

# SKILL.md frontmatter parser
# Returns JSON: {"name": "...", "description": "..."}
parse_frontmatter() {
    local file="$1"
    if [[ ! -f "$file" ]]; then
        echo '{"error": "File not found"}'
        return 1
    fi
    
    # Extract only the FIRST block between --- and ---
    local frontmatter
    # Use sed to get lines from first --- to the next ---
    frontmatter=$(sed -n '/^---$/,/^---$/p' "$file" | sed -n '1,/^---$/p' | sed '1d;$d')
    
    if [[ -z "$frontmatter" ]]; then
        echo '{"name": "", "description": ""}'
        return 0
    fi
    
    # Simple YAML key extraction
    local name=$(echo "$frontmatter" | grep "^name:" | head -n 1 | cut -d: -f2- | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/^"//;s/"$//;s/^'\''//;s/'\''$//')
    local description=$(echo "$frontmatter" | grep "^description:" | head -n 1 | cut -d: -f2- | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/^"//;s/"$//;s/^'\''//;s/'\''$//')
    
    jq -nc --arg name "$name" --arg desc "$description" '{name: $name, description: $desc}'
}

# Recursive skill discovery
# Finds all SKILL.md files under a root path and returns JSON array
# Each entry: {"name": "...", "description": "...", "path": "...", "skill_dir": "..."}
# Usage: discover_skills "/path/to/search/root"
discover_skills() {
    local root_path="$1"
    local results=()

    if [[ ! -d "$root_path" ]]; then
        echo '[]'
        return 0
    fi

    while read -r skill_file; do
        local skill_dir="$(dirname "$skill_file")"
        local dir_name="$(basename "$skill_dir")"
        local rel_path="${skill_dir#$root_path/}"

        # Parse frontmatter for name/description
        local fm_data="$(parse_frontmatter "$skill_file")"
        local name=$(echo "$fm_data" | jq -r '.name // empty')
        [[ -z "$name" || "$name" == "null" ]] && name="$dir_name"
        local desc=$(echo "$fm_data" | jq -r '.description // empty')

        results+=("$(jq -nc \
            --arg name "$name" \
            --arg desc "$desc" \
            --arg path "$rel_path" \
            --arg skill_dir "$skill_dir" \
            '{name: $name, description: $desc, path: $path, skill_dir: $skill_dir}')")
    done < <(find "$root_path" -name "SKILL.md" -not -path "*/.git/*")

    if [[ ${#results[@]} -eq 0 ]]; then
        echo '[]'
    else
        printf '%s\n' "${results[@]}" | jq -sc .
    fi
}
