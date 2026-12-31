---
name: run-be
description: Start ART-ERP-BE API on Mac; skip if /health already returns 200
---

Chỉ chạy trên máy MAC không SSH đến server hay VM nào cả.

# Run BE (ART-ERP-BE)

Start the new backend `ART-ERP-BE` on the Mac.

Config file: `ART-ERP-BE/.env`

At **runtime**, load that file into process environment variables so they override `appsettings.json`. ASP.NET Core maps `__` to nested keys (`ConnectionStrings__Catalog` → `ConnectionStrings:Catalog`).

`ART-ERP-BE/scripts/run-be.sh` loads `.env` before starting services. Do **not** `source` the file: values contain `;` and spaces.

Health URL: `http://127.0.0.1:5080/health`

1. Probe:

```bash
ART-ERP-BE/scripts/run-be.sh --health
```

2. Exit 0 → already running. Report the printed URL and stop. Do **not** start a second instance.

3. Exit 1 → start in **one** background terminal:

```bash
ART-ERP-BE/scripts/run-be.sh
```

The start command loads `ART-ERP-BE/.env` into environment variables, then starts the services. Child `dotnet` processes inherit those variables.

4. Wait until `--health` exits 0. Report `http://127.0.0.1:5080/health`.

If start fails, report the script/API error and stop.
