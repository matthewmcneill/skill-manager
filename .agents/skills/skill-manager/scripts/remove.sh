#!/usr/bin/env zsh

# remove.sh — Remove a skill from a project

# Source common utilities
SCRIPT_DIR="${0:A:h}"
source "$SCRIPT_DIR/lib/common.sh"

# Parse JSON input
INPUT="${1:-"{}"}"
if ! echo "$INPUT" | jq . >/dev/null 2>&1; then
    json_error "Invalid JSON input" "Please provide a valid JSON object"
fi

NAME=$(echo "$INPUT" | jq -r '.name // empty')
PROJECT_PATH=$(echo "$INPUT" | jq -r '.project // empty')
PURGE=$(echo "$INPUT" | jq -r '.purge // false')
FORCE=$(echo "$INPUT" | jq -r '.force // false')

if [[ -z "$NAME" ]]; then
    json_error "Missing skill name" "Provide 'name' in JSON input"
fi

if [[ -z "$PROJECT_PATH" ]]; then
    json_error "Missing project path" "Provide 'project' in JSON input. Example: {\"name\": \"old-skill\", \"project\": \".\"}"
fi

# Load global config and resolve project paths
load_config
resolve_project "$PROJECT_PATH"

# Special case: removing skill-manager itself
if [[ "$NAME" == "skill-manager" && "$FORCE" != "true" ]]; then
    json_error "Warning: You are attempting to remove 'skill-manager' itself." "Use {\"force\": true} if you really want to do this. Note that this script will be deleted."
fi

PROJECT_SKILL_DIR="$SKILLS_DIR/$NAME"

# 1. Validate the skill exists in the project
if [[ ! -d "$PROJECT_SKILL_DIR" ]]; then
    json_error "Skill '$NAME' not found in project" "Check the skill name or project path"
fi

# 2. Remove the skill directory
rm -rf "$PROJECT_SKILL_DIR"

# 3. Update the project's manifest (skills.json or workspace.json)
if [[ -f "$WORKSPACE_FILE" ]]; then
    TMP_WORKSPACE=$(mktemp)
    jq --arg name "$NAME" \
       'del(.skills[$name])' \
       "$WORKSPACE_FILE" > "$TMP_WORKSPACE" && mv "$TMP_WORKSPACE" "$WORKSPACE_FILE"
fi

PURGED=false
REGISTRY_COMMIT="null"

# 4. Handle purge (remove from global registry)
if [[ "$PURGE" == "true" ]]; then
    REGISTRY_SKILL_DIR="$SKILL_REGISTRY_PATH/$NAME"
    
    if [[ -d "$REGISTRY_SKILL_DIR" ]]; then
        rm -rf "$REGISTRY_SKILL_DIR"
        
        # Update registry.json
        TMP_REGISTRY=$(mktemp)
        jq --arg name "$NAME" \
           'del(.skills[$name])' \
           "$SKILL_REGISTRY_PATH/registry.json" > "$TMP_REGISTRY" && mv "$TMP_REGISTRY" "$SKILL_REGISTRY_PATH/registry.json"
        
        # Commit to registry
        (cd "$SKILL_REGISTRY_PATH" && git add . >/dev/null 2>&1 && git commit -m "Remove skill $NAME (purged)" >/dev/null 2>&1)
        REGISTRY_COMMIT=$(cd "$SKILL_REGISTRY_PATH" && git rev-parse HEAD)
        PURGED=true
    fi
fi

# Return JSON response
json_response "status" "removed" \
              "name" "$NAME" \
              "removedFrom" "$PROJECT_ROOT" \
              "purged" "$PURGED" \
              "registryCommit" "$REGISTRY_COMMIT"
