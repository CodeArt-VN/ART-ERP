---
name: ide-local
description: Starts, stops, builds, or health-checks local ART-ERP BE/FE, switches env, or writes temp SQL. Use when the user asks to run local, start FE/BE, rebuild, or change CURRENT_ENV.
---

# Local ART-ERP

BE is `ART-DMS` (IIS Express in the Parallels VM). FE is `ART-ERP-FE`. `ART-ERP-BE/` is not the API.

Slash commands: `start-local`, `start-be`, `start-fe`, `stop-be`, `rebuild-be`, `build-dms`, `build-web`.

## Load env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

Use variables from that file. Do not hardcode ports, VM IPs, or share names. Switch env by editing `CURRENT_ENV` in `.env/worktree.env`.

## Health

```bash
cd ART-DMS && ./scripts/be-health.sh
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "$FE_HEALTH_URL"
```

Any HTTP status from `be-health.sh` means BE is up — leave it alone. Do not treat Mac `localhost:${BE_PORT}` as BE up/down.

## Start

- BE down: `cd ART-DMS && ./scripts/run-dms.sh`
- BE up: do not call `run-dms.sh` (it kills IIS Express)
- After BE edits that must be live: `./scripts/build-dms.sh`, then `NO_BUILD=1 ./scripts/run-dms.sh` only if the API was stopped
- FE: `cd ART-ERP-FE && ionic serve --port "$FE_PORT"`. One listener per app
- Do not start FE with `npm start`, `ng serve`, or `npm run dev`
- Do not run MSBuild, `dotnet`, or IIS Express on macOS
- Do not edit `environment.ts` just to start

## Temp SQL / probes

Write one-shot files only under `tools/temp/`. Delete ad-hoc probes after the run. Do not put them in `ART-DMS/scripts/` or `ART-ERP-FE/scripts/`.
