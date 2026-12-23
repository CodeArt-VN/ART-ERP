---
name: publish-be
description: Publish ART-DMS to the CURRENT_ENV server via tools/publish-be/publish-be.sh
---

# Publish BE

Publish BE only. Do not publish FE.

From the repo root on the Mac host:

```bash
./tools/publish-be/publish-be.sh
```

The script loads `.env/worktree.env` → `CURRENT_ENV` itself. Do not run `build-dms.sh` separately first. Steps:

1. Build prod → `ART-DMS/API/bin/publish`.
2. Hash local files.
3. Download the server's `bin/deploy-hash.json` to `tools/temp/publish-be`.
4. Compare to get new/changed files.
5. Copy those files to `tools/temp/publish-be/package`, keeping folders.
6. Copy them straight into the matching server folders (no zip, no backup, nothing deleted).
7. Verify the hash of every copied file on the server.
8. Push the new `deploy-hash.json` for the next compare.
9. Health check `api/v1/health?version`, then remove temp files.

Options, only when the user asks:

- `--no-build`: deploy the existing `ART-DMS/API/bin/publish`.
- `--dry-run`: steps 2-4 only; nothing written to the server.

To publish another env, change `CURRENT_ENV` first.

Root `*.config` and `Uploads/` belong to the server: created when missing, never overwritten. Report every `KEPT` line so the user can merge those files by hand.

If the script exits non-zero, report the failing step and its error, then stop. Do not upload, unzip, or delete anything on the server by hand.

On success, report the env, new/changed/uploaded counts, health check HTTP code, and the `version` and `buildTime` returned by the server.
