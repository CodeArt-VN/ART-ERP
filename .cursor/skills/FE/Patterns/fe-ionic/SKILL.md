---
name: fe-ionic
description: >-
  ART-ERP-FE HTML component choice: prefer app-* over raw ion-input/select/table;
  allowed ion-* shell/grid/list/button tags; overlays via ModalController /
  fe-popup / env.showMessage. Use when editing .html or choosing ion-*/app-*
  tags — not for visual density/tokens (fe-ui-design) or a single control’s
  field API. Index: https://ionicframework.com/docs/api
---

# FE Ionic (which tag)

[Ionic API Index](https://ionicframework.com/docs/api) = vocabulary, not a paste license. **Look/density/tokens** → `fe-ui-design`. Done-gate → `fe-pm-ui-acceptance`.

Before a new tag in `.html`:

1. Job has an **`app-*` skill** (routing “FE control”) → use it.
2. Else copy `_template/flat` / `flat-detail` / `fe-popup`.
3. Else only an **Allowed** `ion-*` below, correct slots/`color`/`fill`.
4. Unsure of props/events → that component’s Ionic doc — do not invent attributes.

## Job → component

| Job | Use | Do not |
| --- | --- | --- |
| Detail/popup form field | `app-form-control` (`fe-form-control`) | Page-level `ion-input` / `ion-textarea` / `ion-select` / `ion-datetime` / `ion-checkbox` / `ion-toggle` / `ion-range` |
| Input without label chrome | `app-input-control` (`fe-input-control`) only when screen already needs it | Sibling form-control + input-control for same field |
| CRUD list/table | `app-data-table` (`fe-data-table`) | Hand-rolled `ion-list` + infinite scroll; `<table>` soup |
| Page header actions | `app-toolbar` in `ion-header` (`fe-toolbar`) | Duplicate PageBase action bars |
| Page title / remark | `app-page-title` (`fe-page-title`) | Ad-hoc `<h1>` outside pattern |
| Empty / loading | `app-page-message` (`fe-page-message`) | Blank content or one-off spinner markup |
| Popup / sheet | `fe-popup` + `ModalController` | Footer `ion-buttons`, `expand="block"` Save, missing `.edit-box` |
| Toast / soft message | `env.showMessage` | Inline `ion-toast` per page |
| Confirm / alert | `AlertController` / PageBase helpers | Paste `ion-alert` into page HTML |
| Long non-table list | `app-virtual-viewport` when needed | Unbounded heavy `ion-item` `@for` |
| Quill / HTML body | form-control `type: 'editor'` (`fe-quill-editor`) | Bare `textarea` / new editor |
| Reorder | `app-reorder` / existing `ion-reorder-group` (`fe-reorder`) | New drag library |

Repo majority: thousands of `app-form-control` vs few raw `ion-input` — prefer the majority.

## Allowed `ion-*` (structure)

| Family | Tags | Notes |
| --- | --- | --- |
| Shell | `ion-header`, `ion-footer`, `ion-toolbar`, `ion-title`, `ion-buttons`, `ion-content` | Routed toolbar body = `app-toolbar`; popup chrome = `fe-popup` |
| Grid | `ion-grid`, `ion-row`, `ion-col` | Columns only; sizing rhythm → `fe-ui-design` |
| List chrome | `ion-list`, `ion-list-header`, `ion-item`, `ion-label`, `ion-note`, `ion-badge`, `ion-chip` | Side/feature lists OK — not main CRUD table |
| Actions | `ion-button`, `ion-icon`, `ion-fab`, `ion-fab-button` | Icon-only → `slot="icon-only"` on icon |
| In-page nav | `ion-segment`, `ion-segment-button`, `ion-text` | |
| Refresh | `ion-refresher`, `ion-refresher-content` | Only where list already wires `(ionRefresh)` |
| Media | `ion-img`, `ion-avatar`, `ion-thumbnail` | Always image fallback |

## Sparingly (copy an existing screen)

`ion-card*`, `ion-accordion*`, inline `ion-modal`/`ion-popover` (prefer ModalController + popup), raw `ion-checkbox`/`ion-toggle`/`ion-select` for row/view toggles only, `ion-spinner` (prefer page-message), `ion-infinite-scroll` (table infra only), `ion-searchbar` (match existing filter chrome).

## Avoid on new HTML

| Avoid | Prefer |
| --- | --- |
| `ion-input` / `ion-textarea` / OTP / password-toggle as page fields | `app-form-control` |
| `ion-datetime*` / `ion-picker*` as page fields | form-control datetime types |
| `ion-select` + options for master data | form-control ng-select / existing types |
| `ion-action-sheet` / `ion-alert` / `ion-loading` / `ion-toast` in templates | Controllers / `env.showMessage` |
| `ion-menu` / `ion-split-pane` / `ion-tabs` / `ion-router-outlet` / `ion-nav` in a feature page | App shell / `new-fe-crud-page` |
| Raw Ionic Getting Started samples | Re-fit to templates above |

## Slots & events

- `ion-item`: media `slot="start"`; meta/`ion-note` `slot="end"`; text in `ion-label`.
- `ion-button`: text child; side icon `slot="start|end"`; icon-only on `ion-icon`.
- Modal footer full-size actions: `div slot="start|end"` + `ion-button` (`fe-popup`) — not `ion-buttons` (that shrinks to toolbar size).
- `color="primary|secondary|medium|success|warning|danger"`. Bind real Ionic outputs (`ionChange`, …) — no fake `(change)` on `ionChange`-only APIs.
