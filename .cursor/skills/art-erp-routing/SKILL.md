---
name: art-erp-routing
description: >-
  Routes an ART-ERP task to the one skill to read before coding. Use at the
  start of any ART-DMS, ART-ERP-FE, GenCode, CustomAPI, CRUD page, popup,
  UI UX layout/polish, Ionic HTML (`ion-*`/`app-*`), form control, datatable,
  Quill, i18n, BI report, local run, or temp SQL task.
---

# ART-ERP routing

## Before this table (PM gate)

Rule `pm-mcp-tasks`: **Spec required** so the AI knows What/Why/Acceptance. If the ask is a **task** → list or create `PM#` first. If unclear → ask. Then come back here for the tech skill. Detail: `pm-orchestrate`.

Read this file, then read **one** skill from the matching row. Do not implement that area from memory. Component skills stay on demand — open only the control the screen actually uses.

Hard rules still apply: `run-local`, `fe-gencode-api`, `ai-temp-scripts`, `fe-ux-done-gate`, `pm-mcp-tasks`. File-scoped rules: `be-gencode`, `stored-procedure-api`, `fe-ngmodule`.

## Workflow

| Task | Read |
| --- | --- |
| PM / Spec / backlog / gấp / giao việc / create or update `PM#` | `pm-orchestrate` |
| Upgrade verify, tech audit, chore/spike with deliverable | `pm-orchestrate` first (Chore/Spike + Spec), then the tech row below |
| New table, EDMX, partial `BS_*`, CustomDTO, CustomAPI controller | `new-be-custom-api` |
| Stored procedure / SQL result shape | rule `stored-procedure-api` (no extra skill) |
| New or changed list/detail screen, route, `SYS_Form` | `new-fe-crud-page` |
| `pages/<MODULE>/.services`, `runAction`, apiPath mutation | `fe-module-service` |
| Popup / modal chrome | `fe-popup` |
| Visual polish only (density, tokens, SCSS, anti-slop) | `fe-ui-design` |
| Which `ion-*` / `app-*` tag in `.html` | `fe-ionic` |
| UI string, column label, `translate` | `i18n-keys` |
| About to say the screen is done | `fe-pm-ui-acceptance` |
| End-user review: is this form usable in real work | `fe-ux-form-review` |
| Create/edit a saved Dynamic Report or chart | `create-dynamic-report` |
| Start/stop/build local BE or FE | rule `run-local` + slash command (`start-local`, `start-be`, `start-fe`, `stop-be`, `rebuild-be`, `build-dms`, `build-web`) |
| One-shot script or SQL | rule `ai-temp-scripts` |

## FE control (only if that control is in the change)

| Control | Skill |
| --- | --- |
| Detail/popup fields | `fe-form-control` |
| Input without label chrome | `fe-input-control` |
| `SYS_Config` option group | `fe-group-control` |
| Config value row | `fe-field-control` |
| List table | `fe-data-table` |
| Page heading | `fe-page-title` |
| Toolbar | `fe-toolbar` |
| Empty/loading | `fe-page-message` |
| Quill / HTML template | `fe-quill-editor` |
| Formula expand | `fe-formula-expand-modal` |
| Icon / color | `fe-icon-picker`, `fe-color-picker` |
| Address / lat-long / map | `fe-address`, `fe-coordinate-picker`, `fe-map-view` |
| Filter tree / report sidebar | `fe-filter`, `fe-query-filter` |
| Quantity by UoM | `fe-format-quantity` |
| Branch path | `fe-branch-breadcrumbs` |
| History | `fe-history-log` |
| JSON tree | `fe-json-viewer` |
| Inbox vs page notifications | `fe-notifications`, `fe-page-notification` |
| Reorder | `fe-reorder` |
| Long non-table list | `fe-virtual-viewport` |
| PO / SO print slip | `fe-po-note`, `fe-so-note` |
| Summary card | `fe-card-multi-row` |
| Chart host / report widget / report config | `fe-e-chart`, `fe-report-chart`, `fe-report-config` |

Paths: `.cursor/skills/**/SKILL.md` (name matches the folder).
