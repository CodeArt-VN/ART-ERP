---
name: stop-be
description: Stop ART-DMS IIS Express in the Parallels VM from env (does not touch FE)
---

# Stop BE

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

Stop only the API. Do not stop FE / `ionic serve`. Confirm on port `$BE_PORT`.

```bash
prlctl exec "$VM_NAME" cmd /c "taskkill /F /IM iisexpress.exe /T"
```

Confirm from the Mac that `http://${VM_IP_BRIDGE}:${BE_PORT}/` no longer responds, then report stopped. Do not use Mac `localhost:${BE_PORT}` for that check. Do not start the API again unless the user asked.
