# ART-ERP — start BE and FE (AI)

Workspace root. Two apps to run locally:

| App | Folder | What it is |
| --- | --- | --- |
| **BE** | [`ART-DMS`](ART-DMS/) | ASP.NET Web API 2 (.NET Framework 4.7.2). Solution `DMS-Server.sln`. |
| **FE** | [`ART-ERP-FE`](ART-ERP-FE/) | Ionic + Angular 20. Start with `ionic serve --port "$FE_PORT"`. |

`ART-ERP-BE/` is not the API. Do not look for a .NET project there and do not try to `dotnet run` it.

**Worktree env:** [`.env/worktree.env`](.env/worktree.env) selects the active file (`CURRENT_ENV=adora.env`, `adora-dev.env`, …). Ports, Parallels share, and deploy creds live there. **VM IPs are not stored in env** — [`ART-DMS/scripts/be-health.sh`](ART-DMS/scripts/be-health.sh) discovers them from the running VM. Rule: [`.cursor/rules/run-local.mdc`](.cursor/rules/run-local.mdc).

**BE production deploy:** SSH/SCP via [`ART-DMS/scripts/deploy-be-ssh.sh`](ART-DMS/scripts/deploy-be-ssh.sh) (`SSH_BACKEND_PATH` in env — not FTP). FE remains SCP to `FE_DEPLOY_*`.

Agent constraints: [`.cursor/rules/`](.cursor/rules/). Workflows: [`.cursor/skills/`](.cursor/skills/). App notes: [`ART-DMS/README.md`](ART-DMS/README.md), [`ART-ERP-FE/README.md`](ART-ERP-FE/README.md).

---

## Resolve env

```bash
ENV_FILE=".env/$(sed -n 's/^CURRENT_ENV=//p' .env/worktree.env)"
set -a; source "$ENV_FILE"; set +a
```

Use `$BE_PORT`, `$FE_PORT`, `$VM_NAME`, `$FE_HEALTH_URL`, `$PARALLELS_SHARE_UNC`.

---

## Must / must not

**Must**

- Run commands from the Mac host. Repo under `$HOME`; VM sees it via `$PARALLELS_SHARE_UNC`.
- Load env first. Probe BE with `be-health.sh`; check FE with `$FE_HEALTH_URL`. If up, leave that process alone.
- Start BE only with [`ART-DMS/scripts/run-dms.sh`](ART-DMS/scripts/run-dms.sh). Start FE with `ionic serve --port "$FE_PORT"`.
- One BE process (`$BE_PORT`) and one FE process (`$FE_PORT`).

**Must not**

- Do not hardcode ports / VM IPs / share names.
- Do not run MSBuild, `dotnet`, or IIS Express on macOS.
- Do not call `run-dms.sh` when `be-health.sh` succeeds (it kills IIS Express).
- Do not health-check BE via Mac `localhost:${BE_PORT}` — use `be-health.sh`.
- Do not start FE with `npm start`, `ng serve`, or `npm run dev`.
- Do not edit `environment.ts` just to start the apps.
- Do not ask the user to click Run in Visual Studio when these scripts succeed.

---

## 1. Backend — `ART-DMS`

IIS Express listens on `$BE_PORT` inside Parallels VM `$VM_NAME`. Mac URL = live guest IPv4 (shared and/or bridged) from `be-health.sh`.

### Already up?

```bash
cd ART-DMS && ./scripts/be-health.sh
```

Exit 0 (any HTTP status) → skip start. Exit 1 → start:

```bash
cd ART-DMS
./scripts/run-dms.sh
```

| Need | Command |
| --- | --- |
| Build only | `cd ART-DMS && ./scripts/build-dms.sh` |
| Start without rebuild | `cd ART-DMS && NO_BUILD=1 ./scripts/run-dms.sh` |
| Release build | `cd ART-DMS && ./scripts/build-dms.sh Release` |

Stop:

```bash
prlctl exec "$VM_NAME" cmd /c "taskkill /F /IM iisexpress.exe /T"
```

One-time VM setup: [`ART-DMS/README.md`](ART-DMS/README.md#build-and-run-parallels-desktop).

---

## 2. Frontend — `ART-ERP-FE`

App: `$FE_HEALTH_URL`.

```bash
curl -s -o /dev/null -w '%{http_code}\n' --max-time 3 "$FE_HEALTH_URL"
```

`200` → already running. Otherwise:

```bash
cd ART-ERP-FE
npm install     # only when needed
ionic serve --port "$FE_PORT"
```

Login: pick **Local server** matching the live IP from `be-health.sh`.

---

## Order

1. Load env.
2. BE: `./scripts/be-health.sh`, or `./scripts/run-dms.sh`.
3. FE: `$FE_HEALTH_URL`, or `ionic serve --port "$FE_PORT"`.
4. Open FE; choose **Local server**.

---

## Slash commands

| Command | What it does |
| --- | --- |
| `/start-be` | Start API if `be-health.sh` fails |
| `/start-fe` | `ionic serve --port "$FE_PORT"` if down |
| `/start-local` | BE then FE; skip whichever is up |
| `/build-dms` | Debug build only |
| `/rebuild-be` | Build; `NO_BUILD=1 run-dms` only if BE down |
| `/stop-be` | Kill IIS Express in `$VM_NAME` |
