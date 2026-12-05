---
name: start-local
description: Start local BE then FE using .env/worktree.env → CURRENT_ENV (skip whichever is already listening)
---

# Start local (BE + FE)

Do the steps in order. Do not restart an app that is already up.

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

Use `$BE_PORT`, `$FE_PORT`, `$VM_NAME`, `$VM_IP_BRIDGE` from that file (`adora.env`, `adora-dev.env`, …). Do not hardcode ports.

BE runs in Parallels VM `$VM_NAME` (bridged). From the Mac, health-check BE at `${VM_IP_BRIDGE}:${BE_PORT}`, not `localhost:${BE_PORT}`. FE is on the Mac at `localhost:${FE_PORT}`.

## 1. BE

```bash
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "http://${VM_IP_BRIDGE}:${BE_PORT}/"
```

- Any HTTP status → leave BE alone.
- No response → `cd ART-DMS && ./scripts/run-dms.sh` (must bind `$BE_PORT`).

## 2. FE

```bash
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "http://localhost:${FE_PORT}/"
```

- `200` → leave FE alone.
- Otherwise → `cd ART-ERP-FE`, `npm install` only if needed, then `ionic serve --port "$FE_PORT"` in one background terminal. Wait until it listens.

## 3. Report

- BE: `http://${VM_IP_BRIDGE}:${BE_PORT}/`
- FE: `http://localhost:${FE_PORT}/`
- Env: `$ENV_FILE` (`WORKTREE_NAME=$WORKTREE_NAME`)
- Login: choose **Local server** (bridge or share entry in environment).

Do not call `run-dms.sh` when BE already responds. Do not use `npm start` / `ng serve` / `npm run dev` for FE.
