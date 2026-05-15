# ADR: Shell Choice - Zsh over Bash

## Context
The Work Order required support for associative arrays ("require bash 4+ or zsh"). MacOS default `/bin/bash` is version 3.2, which does not support associative arrays.

## Decision
All scripts are written in `zsh` (`#!/usr/bin/env zsh`).

## Rationale
1. **Modern Default**: Zsh is the default interactive shell on macOS.
2. **Native Associative Arrays**: Zsh has native, robust support for associative arrays without requiring the user to install a newer bash via Homebrew.
3. **Consistency**: The `run_command` tool in the agent environment uses zsh, ensuring parity between manual execution and script behavior.
4. **Tool Compatibility**: Zsh handles complex string manipulation and regex (used in URL parsing) more elegantly than bash 3.2.

## Consequences
- The scripts may fail on minimal Linux environments that only have `bash`. However, the current project target is the user's macOS environment.
- Any future worker agents must be aware of the zsh dependency.
