---
name: start-dms
description: Start ART-DMS API using env; probe via be-health.sh (live VM IPs from prlctl)
---

# Start DMS

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

ART-DMS runs in Parallels VM `$VM_NAME`. Port `$BE_PORT`. Do **not** curl Mac `localhost:${BE_PORT}`. Do **not** hardcode VM IPs. This command is for `ART-DMS` only, not `ART-ERP-BE`.

1. Probe from the Mac (live IPv4 from `prlctl` + guest `ipconfig`):

```bash
cd ART-DMS && ./scripts/be-health.sh
```

2. Exit 0 → IIS Express is up. Report the printed URL and stop. Do **not** call `run-dms.sh`.

3. Exit 1 → start:

```bash
cd ART-DMS
./scripts/run-dms.sh
```

4. Report the Mac URL from `be-health.sh` / `run-dms.sh` and `$ENV_FILE`.
