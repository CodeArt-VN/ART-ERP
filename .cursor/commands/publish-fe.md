---
name: publish-fe
description: Publish ART-ERP-FE to the CURRENT_ENV server via tools/publish-fe/publish-fe.sh
---

# Publish FE

Publish FE only. Do not publish BE.

From the repo root on the Mac host (the build takes minutes; wait for the script to finish):

```bash
./tools/publish-fe/publish-fe.sh
```

The script loads `.env/worktree.env` → `CURRENT_ENV` itself. Do not run `npm run build-web` separately first. Steps:

1. Check the server folder and domain are reachable.
2. Build prod: bumps the patch version, writes `ART-ERP-FE/version.json` and `ART-ERP-FE/V{ver}.zip`.
3. Check the zip: intact, `index.html` at its root and pointing to `/V{ver}/`.
4. Upload the zip.
5. Expand it into the server's `V{ver}` folder, check every file, then remove the uploaded zip.
6. Check `/V{ver}/` serves the new `index.html`.
7. Upload `version.json` last, so clients never see a version that is not ready.
8. Check the live `version.json`, then remove temp files.

Options, only when the user asks or the script's error says so:

- `--no-build`: deploy the existing `version.json` and `V{ver}.zip`, without bumping the version.
- `--dry-run`: checks only, on the existing build; nothing written to the server.

To publish another env, change `CURRENT_ENV` first.

If the script exits non-zero, report the failing step and its error, then stop. Do not write replacement commands, and do not upload, expand, or delete anything on the server by hand.

On success, report the env, old and new version, file count, and URL.

Do not wipe `Cache*` for the whole site. Prefer `Cache_[SYS_Status]*` / `Cache_[SYS_Type]*` only if a cache clear is required.
