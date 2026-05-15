# Graveyard: Zsh Local Variable Echoing

## Problem
During the development of `search.sh`, a mysterious line was being echoed to stdout before the JSON response:
`fm_json=$'{\n  "name": "test-skill-1",\n  "description": "A test skill for search verification"\n}'`

This caused `jq` to fail when parsing the output.

## Investigation
- The echo occurred during the assignment `fm_json=$(parse_frontmatter "$skill_file")`.
- It persisted even with `local fm_json` and quotes.
- It looked like `typeset -p` output.
- It was not present when running `parse_frontmatter` in isolation.
- It appeared to be triggered by the combination of `local` and certain assignment patterns within the `while read ... < <(find ...)` loop in `zsh`.

## Attempted Fixes
1. Combining declaration and assignment: `local fm_json="$(...)"` - **FAILED** (still echoed).
2. Using process substitution instead of pipe for the loop - **SUCCESS** for array persistence, but didn't stop the echo.
3. Removing `local` and renaming the variable - **SUCCESS**.

## Recommendation
Avoid using `local` with immediate assignment from a subshell if the output must be clean JSON. If weird echos appear in `zsh` scripts, try removing the `local` keyword or separating declaration from assignment.
