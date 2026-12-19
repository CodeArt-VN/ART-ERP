---
name: fe-ui-design
description: >-
  ART-ERP-FE visual design only: ERP density, spacing, Ionic CSS tokens/utilities,
  dark theme, Vietnamese type, motion, anti-AI-cliché. Use when polishing or
  reviewing layout, SCSS, color, hierarchy, or composition — not for choosing
  which ion-*/app-* tag (that is fe-ionic) and not for wiring a single control.
  Complements fe-pm-ui-acceptance before calling a screen done.
---

# FE UI design (visual)

Look and density for ART-ERP-FE. **Which tag to put in HTML** → skill `fe-ionic`. Control props → that control’s skill. Done-gate → `fe-pm-ui-acceptance`.

Not landing pages / Tailwind demos. Stack: rule `fe-ngmodule` (no zoneless/signals/OnPush migration as UI work).

## Density & anti-slop

- No card soup: whitespace, tonal fills, `1px` hairlines — not a bordered+shadow card per section/metric/row.
- ERP density: primary job fills the viewport; dead columns fail done-gate.
- One primary CTA per screen or modal footer; secondary = outline/clear/text.
- No equal 3-/4-column icon-card grids, purple/indigo/pink gradients, emoji/glow/pill spam, Lorem, marketing heroes on CRUD.
- Empty / Loading / Error must be intentional (page already uses `app-page-message` / `pageConfig.showSpinner` — do not invent a second pattern).

## Color, surface, dark

- Tokens only: `--ion-background-color`, `--ion-item-background`, `--ion-text-color`, `--ion-color-primary|medium|success|warning|danger` (+ `-rgb` / `-shade` / `-tint`).
- Elevation = hairline + tone (`rgba(var(--ion-color-medium-rgb), …)`). Heavy shadow / new glass only where theme `.glass` already exists.
- Accent sparingly: primary for active/focus/primary CTA — not header washes.
- Critical labels/values stay readable — not faint `--ion-color-medium`.
- Dark: cover `html.dark`, `.ion-palette-dark`, and `@media (prefers-color-scheme: dark)` when hardcoding light colors (see PM board/task-modal). Prefer tokens so themes inherit. Do not enable commented `dark.*.css` in `global.scss` or override via per-component `.ios`/`.md` without a product task.

## Type & Vietnamese

- KPIs / money / % / dates / numeric columns: `font-variant-numeric: tabular-nums`.
- Line-height: headings ≥ 1.4, body ≥ 1.5.
- Custom `font-size`: `rem` (not compounding `em`); do not lock `html`/` :root` font-size in `px`.
- Prefer `min-height` / wrap over fixed height when scaled text must stay readable; truncate + title/tooltip only when layout requires it.
- Hierarchy = size + weight + muted color. No second display font. New strings → `i18n-keys`.

## Grid rhythm & CSS utilities

- Form groups: `ion-grid fixed`; label col often `size="12" size-xl="3"`; fields `size="12" size-sm size-xl="4"` (`flat-detail`). Content only in `ion-col`. Prefer `size` / `sizeSm`…`sizeXl` over custom flex/grid SCSS.
- Utilities already in `global.scss` — prefer over page-local spacing/hide: `ion-padding*`, `ion-margin*`, `ion-no-padding`, `ion-text-start|end|…`, `ion-justify-content-*`, `ion-align-items-*`, `ion-hide-{bp}-*`. Do not re-import Ionic core CSS or invent a parallel utility system.

## Motion & load timing

- Transitions ~120–200ms; clear hover / `:focus-visible` / active; no bouncy table/form entrances.
- Heavy DOM-mutating fetch: prefer `ionViewDidEnter` / existing `PageBase` load + spinner over work during enter animation. Refresh-on-visit → `ionViewWillEnter` / PageBase (Ionic may skip `ngOnInit` on back-nav).

## Before finishing visual work

1. 4/8px rhythm; baselines / columns aligned.
2. Fix the two weakest issues (clutter, contrast, VI clip, useless borders, broken dark).
3. Claiming screen done → `fe-pm-ui-acceptance`.
