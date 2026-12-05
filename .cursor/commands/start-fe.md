---
name: start-fe
description: Start ART-ERP-FE with ionic serve using FE_PORT from .env/worktree.env → CURRENT_ENV (skip if already up)
---

# Start FE

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

FE runs on the Mac (port `$FE_PORT`).

1. Check if the app is already up:

```bash
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "http://localhost:${FE_PORT}/"
```

2. `200` → already running. Report that and stop. Do not start a second `ionic serve`.

3. Otherwise, from `ART-ERP-FE`:

```bash
cd ART-ERP-FE
npm install     # only when node_modules is missing or package.json changed
ionic serve --port "$FE_PORT"
```

4. Run in one background terminal. Wait until it is listening. Report `http://localhost:${FE_PORT}/` and `$ENV_FILE`.

Do not use `npm start`, `ng serve`, or `npm run dev`. Do not edit `src/environments/environment.ts` just to start.
