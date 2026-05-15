# Graveyard: Path Resolution & Non-Standard SkillsPath

## Failed Attempt: Hardcoded Standard Paths in `add.sh`
Initially, `add.sh` assumed all remote repositories followed a standard `skills/<name>` directory structure.

## Error Trace
```bash
{
  "error": "Skill not found in cache 'local-skills'",
  "hint": "Try providing a full URL"
}
```
When testing with a local remote where skills were located in `.agents/skills/`, the script failed to find the source directory because it didn't check the `skillsPath` property from `config.json`.

## Resolution
Modified `add.sh` to dynamically retrieve `skillsPath` from the global configuration. This ensures compatibility with any repository structure (monorepos, flat repos, or nested agent-specific repos).

## Lesson Learned
Never assume directory structure for remote sources. Always rely on the metadata provided during remote registration (`add-remote.sh`).
