# ADR: QA Audit Findings & Resolutions

## Decision
Ran a full quality audit using the skill-creator framework. Found 12 issues across 3 severity levels. All resolved.

## P0s (Must Fix)
1. **Description too weak** — Added "pushy" trigger phrases per skill-creator guidance. Later extended with remove/uninstall/delete/prune keywords.
2. **`add-remote` undocumented** — Added to Command Reference in SKILL.md.
3. **`eval` injection risk** — `parse_github_url()` was outputting shell-eval-able strings. Changed to JSON output parsed with `jq -r`.

## P1s (Should Fix)
4. **Incomplete workflows** — Added GitHub URL, new machine, and forked skill workflows.
5. **`local` in non-function scope** — Removed `local` keyword from for-loop in `search.sh`.
6. **`cp -R` inconsistency** — Standardized on rsync-with-fallback pattern.
7. **`json_response()` strings only** — Added `json_response_raw()` companion.
8. **Missing `.gitignore`** — Added with test-env/, __pycache__/, .DS_Store exclusions.

## P2s (Nice to Have)
9. **No output examples** — Added abbreviated output shapes to all commands.
10. **Hardcoded `origin/main`** — Added default branch detection via `symbolic-ref`.
11. **No usage hints** — Improved error messages with expected input format.
12. **Thin trust-tiers.md** — Expanded with examples and Phase 2 enforcement plan.
