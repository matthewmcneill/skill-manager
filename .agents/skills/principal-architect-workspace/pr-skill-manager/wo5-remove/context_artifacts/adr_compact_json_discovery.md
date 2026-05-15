# ADR: Compact JSON for Discovery & Search

## Context
Initial implementations of `discover_skills` and `search_dir` used pretty-printed JSON output from `jq`. This caused `jq -s` (slurp) and `jq -c` (compact) to fail when processing multiple skills from large cached repositories (like the `anthropic` library).

## Decision
1. **Compact JSON Output**: All intermediate discovery results are now generated using `jq -nc`.
2. **One-Line-Per-Object**: The `results` array in shell scripts now stores single-line JSON strings.
3. **Internal Filtering**: Refactored `search.sh` to move filtering and scoring logic *inside* a single `jq` call rather than using a shell `while` loop.

## Rationale
- Shell `printf` and `while read` loops are prone to field splitting and character parsing issues when dealing with multi-line JSON values (especially long descriptions).
- Compact JSON ensures that each object is a single "line" for shell utilities, making the pipeline highly robust.
- Moving scoring to `jq` significantly improves performance when searching thousands of skills.
