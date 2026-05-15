# State: Final File Manifest

## Repository: matthewmcneill/skill-manager
## Branch: main
## Last commit: 6338758

```
.agents/
├── skills.json                    ← Project manifest (replaces workspace.json)
└── skills/
    ├── skill-manager/             ← THE SKILL
    │   ├── SKILL.md               ← Agent instructions (11 commands)
    │   ├── scripts/
    │   │   ├── lib/common.sh      ← Shared: JSON helpers, URL parser, frontmatter
    │   │   ├── init.sh            ← Bootstrap ~/.gemini/skill-library/
    │   │   ├── add.sh             ← Add from registry/cache/URL
    │   │   ├── add-remote.sh      ← Register trusted remote repo
    │   │   ├── install.sh         ← Materialize from skills.json
    │   │   ├── push.sh            ← Project → registry (fork detection)
    │   │   ├── pull.sh            ← Registry → project
    │   │   ├── status.sh          ← Sync/fork status
    │   │   ├── search.sh          ← Search cache + registry
    │   │   ├── refresh.sh         ← Update sparse checkout caches
    │   │   └── remove.sh          ← Remove + optional purge
    │   └── references/
    │       ├── registry-format.md ← JSON schemas
    │       └── trust-tiers.md     ← Tier 1/2/3 spec
    └── principal-architect-workspace/
        └── pr-skill-manager/      ← Build provenance (WO1–WO5)

docs/
├── concept.md
├── design.md                      ← Full architecture document
└── requirements.md

.gitignore                         ← Excludes test-env/, __pycache__, .agents/skills/* (except skill-manager)
README.md                          ← Public-facing documentation
```
