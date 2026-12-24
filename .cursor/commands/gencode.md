---
name: gencode
description: Run T4 GenCode from EDMX, merge outputs into ClassLibrary, API, and FE.
---

# GenCode

Run T4 templates from `ClassLibrary/Model.edmx` and merge generated files into the repo.

From the repo root on the Mac host:

```bash
./tools/gencode.sh
```

The script loads `.env/worktree.env` → `CURRENT_ENV` itself. Steps:

1. Load env, ensure Parallels VM is running.
2. Run `gencode-main.ps1` in the VM (stage + apply).
3. Report new, copy, merge, conflict counts.

To preview without writing:

```bash
./tools/gencode.sh --dry-run
```

To use a specific EDMX baseline (when regenerating over uncommitted GenCode output):

```bash
./tools/gencode.sh --baseline-edmx C:\Temp\Model-baseline.edmx
```

If the script exits non-zero, report the failing step and its error, then stop. Do not manually edit GenCode output: `api-list.ts`, `services.service.ts`, `model-list-interface.ts`, `tbl_*.cs`, `Model.Context.cs`, `APIControllers.cs`.

Outputs:

- `ClassLibrary/tbl_*.cs` — one per EDMX entity/table
- `ClassLibrary/Model.Context.cs` — DbContext
- `API/Controllers/APIControllers.cs` — CRUD REST endpoints
- `ART-ERP-FE/src/app/services/static/api-list.ts` — API list for FE
- `ART-ERP-FE/src/app/services/static/services.service.ts` — FE services
- `ART-ERP-FE/src/app/models/model-list-interface.ts` — FE model interfaces
