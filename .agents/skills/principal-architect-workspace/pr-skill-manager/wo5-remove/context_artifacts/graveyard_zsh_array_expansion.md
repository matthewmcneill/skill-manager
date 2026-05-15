# Graveyard: Zsh Array Expansion Failures

## Issue: `jq: parse error: Invalid literal at line 3`
During the `anthropic` cache search, the system repeatedly failed with parsing errors at column 512+.

## Failed Attempts
1. **Pretty-Printed JSON Capture**: Storing multi-line JSON objects in a Zsh array and using `printf '%s\n' "${results[@]}"` to feed `jq -s`.
   - *Result*: `jq` interpreted the mid-object newlines as end-of-input or garbage data when the stream became large.
2. **Shell-Based Filtering**: Using `while read` and `[[ "${name:l}" == *"$QUERY"* ]]`.
   - *Result*: Too slow for large libraries and failed on skills with special characters or quotes in their descriptions.

## Lessons Learned
- **NEVER** pass multi-line JSON through a shell pipe if you intend to slurp it back into an array.
- Use `jq` for the entire data processing pipeline (filtering, scoring, mapping) whenever possible to avoid shell escaping hell.
