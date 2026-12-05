---
name: rebuild-be
description: Build ART-DMS then start IIS Express only if BE_PORT from env is down
---

# Rebuild BE

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

Port `$BE_PORT` on `$VM_IP_BRIDGE`.

1. Build (always):

```bash
cd ART-DMS
./scripts/build-dms.sh
```

2. Check the API from the Mac (bridged VM — not localhost):

```bash
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "http://${VM_IP_BRIDGE}:${BE_PORT}/"
```

3. Any HTTP status → API still up. Report build done; do **not** call `run-dms.sh` (it kills IIS Express). Do not `taskkill` unless the user asked to restart.

4. No response after build → start without rebuilding again:

```bash
cd ART-DMS
NO_BUILD=1 ./scripts/run-dms.sh
```

5. Report `http://${VM_IP_BRIDGE}:${BE_PORT}/` and `$ENV_FILE`.
