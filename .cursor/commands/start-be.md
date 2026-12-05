---
name: start-be
description: Start ART-DMS API on VM using .env/worktree.env → CURRENT_ENV (skip if already up)
---

# Start BE

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

BE runs in Parallels VM `$VM_NAME` (bridged). Port `$BE_PORT`. From the Mac, do **not** curl `localhost:${BE_PORT}`.

1. Check if the API is already up:

```bash
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "http://${VM_IP_BRIDGE}:${BE_PORT}/"
```

2. Any HTTP status (including 401/403/404) means IIS Express is up. Report that and stop. Do **not** call `run-dms.sh` (it kills IIS Express).

3. No response → start from the Mac host:

```bash
cd ART-DMS
./scripts/run-dms.sh
```

4. When done, report `http://${VM_IP_BRIDGE}:${BE_PORT}/` and `$ENV_FILE`. Do not run MSBuild/`dotnet`/IIS Express on macOS. Do not ask the user to click Run in Visual Studio.
