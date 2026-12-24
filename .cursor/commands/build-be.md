---
name: build-be
description: Build ART-ERP-BE on Mac — Debug, force rebuild, or Release publish
---

# Build BE (ART-ERP-BE)

Build the new backend `ART-ERP-BE` on the Mac with `dotnet`. Do **not** use the Parallels VM. Do **not** build `ART-DMS`.

From the repo root:

```bash
ART-ERP-BE/scripts/build-be.sh [build|rebuild|prod]
```

Pick the mode from the user message / slash args. Default is `build`.

| Mode | When | Command |
|------|------|---------|
| `build` | Build thường | `ART-ERP-BE/scripts/build-be.sh build` |
| `rebuild` | Rebuild (force) | `ART-ERP-BE/scripts/build-be.sh rebuild` |
| `prod` | Build prod | `ART-ERP-BE/scripts/build-be.sh prod` |

- `build`: `dotnet build` Debug, incremental.
- `rebuild`: `dotnet clean` then `dotnet build --no-incremental`.
- `prod`: `dotnet publish` Release → `ART-ERP-BE/publish`.

Report success or the script error. Do not start the API unless the user also asked to run it.
