---
name: pm-orchestrate
description: >-
  Orchestrate ART-ERP PM work via MCP pm_task_*: Spec-first intake, create PM# when
  the ask is a task, triage urgent, clarify/commit Spec into Remark, breakdown,
  dispatch, status. Use for PM/gấp/giao việc/backlog AND any substantive FE/BE
  deliverable (feature, bug, chore, spike, upgrade verify) — not Cursor-only todos.
---

# PM orchestrate (ERP SoT)

MCP tools: `pm_task_list` | `pm_task_get` | `pm_task_upsert`.

**IN-ERP-Dev / demo1 defaults (AI workspace):** Project=`1` (ART-ERP AI), Space=`1` (AI Default Space), Branch=`1`, Workspace=`1` (AI-AGENT). Statuses: `Open` | `InProgress` | `InReview` | `Done` | `Closed`. Headers: `X-ERP-PM-Project-Id` / `Space-Id` / `Branch-Id` (or env `PM_DEFAULT_*`).

## Intake (always, before code)

1. **Spec bắt buộc** — What / Why / Acceptance must be clear (user text, `pm_task_get` Remark, or draft Spec). Spec exists so the AI knows what to do; do not code from vibes.
2. **Đây là task?** (có deliverable: làm / sửa / check-upgrade / audit có follow-up) → `pm_task_list` → nếu chưa có thì `pm_task_upsert` (đúng SubType) với Spec trong Remark → làm dưới `PM#`.
3. **Không rõ** → hỏi lại; không đoán Spec, không bỏ qua PM.
4. Câu hỏi kiến thức thuần (không deliverable) → trả lời, không tạo task.

## Schedule fields (required on create)

Every `pm_task_upsert` **create** for Task/Todo/Milestone must set these **5** datetimes (UI schedule):

| Field | Meaning |
|-------|---------|
| `StartDate` | Actual start |
| `EndDate` | Actual end (on create may equal plan end; set real finish when Done) |
| `StartDatePlan` | Planned start |
| `EndDatePlan` | Planned end — drives urgent triage |
| `Deadline` | Deadline (usually = `EndDatePlan` unless tighter) |

ISO local like `2026-12-18T21:00:00`. If user did not give dates: start = now; end/deadline = now + (Priority 1→1d, 2→3d, else 7d). MCP create defaults fill blanks after redeploy; agents still pass them explicitly. Never leave `EndDatePlan`/`Deadline` null on open work.

**Until ART-ERP-MCP is redeployed with `Deadline` on `pm_task_upsert`:** pass `Deadline` (and any other extra columns) via `data: { Deadline: "…" }` so it merges into the ERP payload. After redeploy, top-level `Deadline` works.

## Taxonomy (2 levels)

**Type (structure):** `Project` → `Folder`|`Project` → `List`|`Backlog` → `Task` → `Todo`|`Milestone`

**SubType (on Task/Todo/Milestone only):**

| SubType | Use |
|---------|-----|
| Feature | Epic / delivery story |
| Spec | Requirements node; Remark = Spec HTML |
| Bug / Issue / Feedback | Defects & input |
| Chore / Spike | Tech / research |
| Lesson / Decision / Risk | Learning & PM records |

## Urgent predicate

`pm_task_list({ urgent: true })` → open + not Done + (`Priority=1` OR `EndDatePlan<=today` OR (`Priority=2` AND `EndDatePlan<=+3d`)). Sort Priority, EndDatePlan. Do **not** invent another tool.

## Spec in Remark (human UI Content)

Remark = **Content Quill** — người dùng đọc trên UI, không phải log kỹ thuật cho AI.

### Must (readable HTML)

- Write **pretty HTML** with real newlines between blocks (same shape as `useSpecTemplate: true`). Never mash the whole Spec into one line.
- Quill-safe tags only: `h2`, `p`, `ul`/`ol`/`li`, `strong`, `em`, `br`. No markdown, no code fences, no raw `PM#` dump walls.
- **Language for humans:** Vietnamese body (or bilingual short). Section titles may stay English to match template (`Meta`, `Why`, `Acceptance`…).
- Feature/Spec/Chore parent: fill Meta, Why, Acceptance (required), Non-goals, DoD; add Personas/Stories only when product-facing. Soft cap ~3–4k.
- Leaf Todo: 1–3 short `<p>` / `<ul>` DoD sentences — not a second Spec.
- **Name** on the task = short human title (what / outcome). Path, symbol, import string → child DoD or Acceptance bullet, not the Name.
- Prefer `useSpecTemplate: true` then replace `…` placeholders; or copy that newline structure when writing Remark yourself.
- How/tech detail → child Names + FE/BE skills — not a Remark dump of file lists.

### Bad vs good

```text
BAD:  <h2>Meta</h2><p>…</p><h2>Acceptance</h2><ul><li>…</li></ul>   (one line)
GOOD: <h2>Meta</h2>\n<p>…</p>\n<h2>Acceptance</h2>\n<ul>\n<li>…</li>\n</ul>
BAD Name: FE — pos-shift.service ModalController import → @ionic/angular/lazy
GOOD Name: Sửa import Ionic ModalController (lazy)
```

## Intent router

| Intent | Steps |
|--------|--------|
| `triage` | `erp_ping` → `pm_task_list({ urgent:true })` → summarize for user → wait for assign |
| `clarify` | Multi-role **checklist** (Sale / QL / ngành) → conflict table → draft Spec — **no upsert, no code** |
| `commit-spec` | After human OK → `pm_task_upsert` Feature (+ Spec child if needed) **with 5 schedule fields**; Open questions = NONE |
| `breakdown` | Children under Feature `IDParent`; Names = actionable DoD; each child gets its own 5 schedule fields |
| `dispatch` | Cap ≤5 subagents; prompt = `PM#Id` + DoD from get; leaf-only upsert |
| `status` | Upsert Status/Progress/IsOpen; FE Done only after UX gate |
| `report` | `get` epic + `children:true` (compact) → gaps vs Acceptance |

Examples: “Hôm nay gấp?” → `triage`→`dispatch`. “Làm form X” → `clarify`→`commit-spec`→`breakdown`→`dispatch`→`status`.

## Human gates

1. After clarify — no create until confirm (unless user already gave clear Spec + “làm đi”).  
2. Spec (Acceptance) known before Feature/Chore/Spike upsert and before code.  
3. Code / deep audit only after `PM#` exists when the ask is a task.  
4. FE Done only after UX acceptance.  
5. Unclear scope → ask; never skip Spec + PM for “check giúp” deliverables.

## Token rules

- List compact (default). Get Remark only when needed.  
- Cap dispatch ≤5; stop batch on MCP 401 / reconnect.  
- TodoWrite = `PM#123 …` mirror only.  
- `.cursor/plans` = temporary bridge — prefer PM after commit-spec.
