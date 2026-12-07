---
name: start-local
description: Start local BE then FE using env; BE probe via be-health.sh (live VM IPs)
---

# Start local (BE + FE)

## 0. Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

## 1. BE

```bash
cd ART-DMS && ./scripts/be-health.sh
```

- Exit 0 → leave BE alone (use printed live URL).
- Exit 1 → `cd ART-DMS && ./scripts/run-dms.sh`.

## 2. FE

```bash
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "$FE_HEALTH_URL"
```

- `200` → leave FE alone.
- Else → `cd ART-ERP-FE && ionic serve --port "$FE_PORT"` in one background terminal.

## 3. Report

- BE: URL from `be-health.sh`
- FE: `$FE_HEALTH_URL`
- Env: `$ENV_FILE`
