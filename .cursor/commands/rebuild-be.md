---
name: rebuild-be
description: Build ART-DMS; start IIS only if be-health.sh finds no reachable live VM URL
---

# Rebuild BE

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

1. `cd ART-DMS && ./scripts/build-dms.sh`
2. `./scripts/be-health.sh` — exit 0 → stop (do not `run-dms.sh`)
3. Exit 1 → `NO_BUILD=1 ./scripts/run-dms.sh`
4. Report Mac URL from `be-health.sh` / run-dms and `$ENV_FILE`
