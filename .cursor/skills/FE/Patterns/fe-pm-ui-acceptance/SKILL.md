---
name: fe-pm-ui-acceptance
description: >-
  PM/BA acceptance gate before marking an ART-ERP-FE screen done. Use when
  finishing a CRUD/detail/editor/template page, reporting UI complete, or
  reviewing Quill/token layouts so agents do not ship empty sidebars or
  textarea-as-document editors. Includes CLM (contract management) authoring
  patterns for template/document screens.
---

# FE PM UI acceptance

Use this skill whenever a FE screen is about to be called **done** (especially Contract / template / Quill / list-detail).

## Roles

| Role | Must |
| --- | --- |
| **BA** | Job-to-be-done, empty states, field visibility (system vs user), i18n keys, acceptance bullets; for CLM — research industry patterns before layout |
| **Designer / Dev** | Author-first composition (document canvas dominant); not stacked CRUD tabs looking like student homework |
| **PM** | Blocks "xong" until CTO-demo / client-handoff bar passes; updates rules/skills when a class of bug repeats |

## CLM research baseline (contract template screens)

Industry CLM (Zoho Contracts, Conga, SpotDraft, Outlaw Draft):

1. **Author-first** — open on the document body, not Settings/metadata.
2. **Merge fields / variables** — persistent sidebar grouped by domain; click inserts into caret.
3. **Clause library** — searchable master–detail (list + editor), not a flat ion-list dumping into a form below.
4. **Preview as paper** — document preview reads as a contract sheet, not raw HTML in a note.
5. **Settings secondary** — Code/Name/audit after the writing surface.

Out of scope unless asked: full redlining, multi-party comments, Word sync.

## Template / rich-content screens

Canonical Quill wiring: skill `fe-quill-editor`.

Checklist:

1. Body field is `type: 'editor'` (not `textarea`) for HTML document content.
2. Token list (if any) has **`Group` + `SubGroup`** on every leaf — otherwise left panel is search-only emptiness.
3. Preview ↔ edit + Save are one composition with the editor (command bar).
4. No seed/internal remark in the title (`Wave C seed`, etc.).
5. Desktop look: writing surface is dominant; no unexplained dead column; clause library is split-pane.
6. Default tab for existing Id = Document; new record = Settings (name/code required first).
7. Empty states explain the next action (write body / pick clause).

Canonical page: `ART-ERP-FE/src/app/pages/CRM/crm-contract-template-detail/`.

## System fields

Do not put amendment/parent linkage (`RefContractID`, `IDParentContract`) as free `ng-select` on normal create/edit. Show read-only when the record is an amendment; create via the amendment action.

## Done report format

Only after checklist:

- URL verified (`#/…`)
- What the buyer can do in 30s
- What was explicitly out of scope

Never: "wired Quill" alone.
