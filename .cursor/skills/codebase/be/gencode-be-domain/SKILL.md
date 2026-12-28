---
name: gencode-be-domain
description: >-
  Generates ART-ERP-BE CRUD domains from SQL Server tables with CA.DtoGen, for a whole module (tbl_<Module>_*) or one table.
  Use when adding a domain, generating a module, or refreshing DTOs after a schema change in ART-ERP-BE.
paths:
  - ART-ERP-BE/**
---

# Generate ART-ERP-BE domains

`CA.DtoGen` turns each `tbl_<Module>_<Domain>` table into:

```
ART-ERP-BE/src/Services/CA.<Module>/Features/<Domain>/BS/
├── DTO_<Domain>.generated.cs   # Overwritten on every run. Never hand-edit.
└── BS_<Domain>.cs              # Created only when missing, with an empty Hooks.
```

No endpoint file is needed. `Program.cs` maps `/api/v1/<Module>/<Domain>` through `app.MapCrudFeatures(...)`.

## Steps

1. Check that the service `ART-ERP-BE/src/Services/CA.<Module>` exists and its `Program.cs` calls `MapCrudFeatures`. If it does not, stop and report. Do not create a service unless asked.
2. Preview from the repo root:
   ```bash
   dotnet run --project ART-ERP-BE/tools/CA.DtoGen -- --module PM --dry-run
   ```
3. Review the preview. Every new domain exposes a full CRUD API. Leave out internal tables with `--exclude`.
4. Run the same command without `--dry-run`.
5. Read `git diff` of the updated DTOs. Fix `BS_<Domain>.cs` and `DTO_<Domain>.cs` that use renamed or removed columns.
6. Build with `ART-ERP-BE/scripts/build-be.sh`. The build also runs `MapCrudFeatures`, so a broken domain fails here.
7. Report created, updated and skipped domains.

## Commands

```bash
# Whole module
dotnet run --project ART-ERP-BE/tools/CA.DtoGen -- --module PM
# One table
dotnet run --project ART-ERP-BE/tools/CA.DtoGen -- --table dbo.tbl_PM_Task
# Subset or exclusions (domain or table names)
dotnet run --project ART-ERP-BE/tools/CA.DtoGen -- --module PM --only Task,Space
dotnet run --project ART-ERP-BE/tools/CA.DtoGen -- --module PM --exclude TaskLog
# Module hosted by a differently named service (route prefix is the one in that Program.cs)
dotnet run --project ART-ERP-BE/tools/CA.DtoGen -- --module LIST --service CA.MasterData
# DTO only, to a custom place
dotnet run --project ART-ERP-BE/tools/CA.DtoGen -- --table dbo.tbl_PM_Task --namespace CA.PM.Features.Task --out <dir>
```

The connection comes from `CA_DTOGEN_CONNECTION`, or else `ConnectionStrings:Default` in the service `appsettings.json`. Never print it.

## After generating

- Put validation, defaults and other behavior in `BS_<Domain>.Hooks`. See the CRUD Hooks section of `.cursor/rules/be-code.mdc`.
- Put extra fields in `BS/DTO_<Domain>.cs` as a partial `<Domain>Dto`.
- Column summaries come from the SQL Server `MS_Description` extended property.
- Tables without a non-null `int` `Id` are skipped.
- A domain named like a common type (`Task`, `View`) can shadow it. Use an alias such as `using AsyncTask = System.Threading.Tasks.Task;`.
