---
name: pm-orchestrate
description: >-
  Orchestrate ART-ERP PM work via MCP pm_task_*: triage urgent (Priority+EndDatePlan),
  clarify/commit Spec into Remark, breakdown Feature children, dispatch leaf subagents,
  update status. Use when user asks about PM tasks, gấp/urgent work, giao việc, feature
  from intent, bug/issue tracking, or project backlog — not Cursor-only todos.
---

# PM orchestrate (ERP SoT)

MCP tools: `pm_task_list` | `pm_task_get` | `pm_task_upsert`. Config: `PM_DEFAULT_PROJECT_ID` (+ Space/Branch).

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

Feature/Spec Remark = short HTML: Meta, Why, Personas, Stories, **Acceptance**, Non-goals, Data/permission, DoD, Open questions, Clarify log. Soft cap ~3–4k. Leaf = short DoD/note. `useSpecTemplate: true` on upsert seeds template. How/tech → child task Names + FE/BE skills — not Remark dump.

## Intent router

| Intent | Steps |
|--------|--------|
| `triage` | `erp_ping` → `pm_task_list({ urgent:true })` → summarize for user → wait for assign |
| `clarify` | Multi-role **checklist** (Sale / QL / ngành) → conflict table → draft Spec — **no upsert, no code** |
| `commit-spec` | After human OK → `pm_task_upsert` Feature (+ Spec child if needed); Open questions = NONE |
| `breakdown` | Children under Feature `IDParent`; Names = actionable DoD |
| `dispatch` | Cap ≤5 subagents; prompt = `PM#Id` + DoD from get; leaf-only upsert |
| `status` | Upsert Status/Progress/IsOpen; FE Done only after UX gate |
| `report` | `get` epic + `children:true` (compact) → gaps vs Acceptance |

Examples: “Hôm nay gấp?” → `triage`→`dispatch`. “Làm form X” → `clarify`→`commit-spec`→`breakdown`→`dispatch`→`status`.

## Human gates

1. After clarify — no create until confirm.  
2. Spec APPROVED before Feature upsert.  
3. Code only after `PM#` exists.  
4. FE Done only after UX acceptance.

## Token rules

- List compact (default). Get Remark only when needed.  
- Cap dispatch ≤5; stop batch on MCP 401 / reconnect.  
- TodoWrite = `PM#123 …` mirror only.  
- `.cursor/plans` = temporary bridge — prefer PM after commit-spec.
