# Graveyard: WO2 Implementation Challenges

## 1. JQ Syntax Errors in Test Script
During integration testing, a missing closing brace in a `jq` command caused `registry.json` updates to fail silently or corrupted the file.
- **Lesson**: Always validate JSON output before moving or overwriting target configuration files. Use temporary files (`mktemp`) for safe atomic updates.

## 2. Test Environment Data Isolation
Initial tests were run in a mocked environment that didn't fully simulate the git initialization state of the registry.
- **Resolution**: Ensured `init.sh` is called at the start of the integration test to establish a clean, known-good registry state.

## 3. Path Resolution Ambiguity
There was initial confusion about whether scripts should live in the root `scripts/` or within the `skill-manager` skill directory.
- **Resolution**: Anchored all core logic within the `skill-manager` skill directory (`.agents/skills/skill-manager/scripts/`) to maintain self-dogfooding integrity.
