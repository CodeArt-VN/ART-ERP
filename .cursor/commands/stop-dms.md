---
name: stop-dms
description: Stop ART-DMS IIS Express; confirm down with be-health.sh (live VM IPs)
---

# Stop DMS

This command is for `ART-DMS` only, not `ART-ERP-BE`.

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
prlctl exec "$VM_NAME" cmd /c "taskkill /F /IM iisexpress.exe /T"
cd ART-DMS && ./scripts/be-health.sh   # must exit 1
```

Do not stop FE. Do not use Mac `localhost:${BE_PORT}`.
