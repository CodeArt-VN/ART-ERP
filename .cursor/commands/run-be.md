---
name: run-be
description: Start ART-ERP-BE API on Mac; skip if /health already returns 200
---

# Run BE (ART-ERP-BE)

Start the new backend `ART-ERP-BE` on the Mac. Do **not** use the Parallels VM. Do **not** start `ART-DMS` (`/start-dms`).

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

4. Wait until `--health` exits 0. Report `http://127.0.0.1:5080/health`.

If start fails, report the script/API error and stop.
