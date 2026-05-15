# Graveyard: Merge Conflicts from Parallel SKILL.md Edits

## What Happened
The QA worker and the principal architect both modified SKILL.md on separate branches:
- PA branch (`pr-skill-manager`): added `<SKILL_DIR>` paths, output examples, `add-remote` command
- QA branch (`pr-skill-manager-qa-fixes`): updated description, added workflows

Both touched the Command Reference section → 9 conflict markers on merge.

## Resolution
Used `git checkout --ours` to keep the PA version (which had the structural improvements), then verified the worker's non-conflicting changes (description, workflows, script fixes) had auto-merged correctly. The user's own edits (applied via the editor) were already on the `--ours` side.

## Lesson for Future
When delegating to worker agents, partition SKILL.md changes clearly:
- Workers should NOT touch the Command Reference section if the PA is also refactoring it
- Better: have the PA make structural changes first, commit, then rebase the worker branch before it starts
