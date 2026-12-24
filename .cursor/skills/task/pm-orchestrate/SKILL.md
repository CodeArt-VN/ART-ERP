---
name: pm-orchestrate
description: >-
  Manages ART-ERP PM tasks via MCP pm_task_*. Use when the user asks about tasks, backlog, urgent work, PM#, or to open, close, or update a task.
---

# PM orchestrate (ERP SoT)

MCP tools: `pm_task_list` | `pm_task_get` | `pm_task_upsert` | `pm_task_batch`.
Map: list=`GET PM/Task`, get=`GET PM/Task/{id}`, upsert=`POST` create / `PUT` patch, batch=same APIs tuần tự.

**IN-ERP-Dev / demo1 defaults (AI workspace):** Project=`1` (ART-ERP AI), Space=`1` (AI Default Space), Branch=`1`, Workspace=`1` (AI-AGENT). Status (space 1): `Open` | `InProgress` | `InReview` | `Done` | `Closed`. `Backlog` là **Type**, không phải Status. `IsOpen` là cột thật trên `PM_Task`. Headers: `X-ERP-PM-Project-Id` / `Space-Id` / `Branch-Id` (or env `PM_DEFAULT_*`).

## Tool params (đúng tên)

| Việc | Gọi |
|------|-----|
| List con | `pm_task_list({ IDParent: 245 })` hoặc `pm_task_get({ id: 245, children: true })` |
| List project | `pm_task_list({ IDProject: 1 })` — mặc định header/project 1 |
| Tìm tên | `pm_task_list({ Keyword: "Phase 0.1" })` |
| Urgent | `pm_task_list({ urgent: true })` |
| Get 1 task | `pm_task_get({ id: 308 })` (`Id` cũng được) |
| Tạo | `pm_task_upsert({ Name, Type, … })` không `Id` |
| Sửa | `pm_task_upsert({ Id: 308, Status: "Done", Progress: 100, IsOpen: false })` — **chỉ field đổi** |

Alias list được MCP nhận: `parent`=`IDParent`, `projectId`=`IDProject`. Vẫn ưu tiên tên GenCode. Không dùng `parent`/`projectId` như tên duy nhất trong skill/prompt.

`PUT PM/Task/{id}` là **patch**: field không gửi giữ nguyên. Không gửi `null` (MCP strip null; BE ghi null nếu vẫn nhận). Create defaults (`Type=Task`, `Status=Open`, `IsOpen=true`, 5 ngày) **chỉ lúc tạo**. Sau upsert, đọc `item` MCP trả về (server GET lại vì PUT = HTTP 204). Nếu `item` trống thì `pm_task_get`.

Cấm Status ngoài 5 mã space. Status lạ → UI board không có cột.

## Intake

Use this skill when the user asks about tasks, backlog, urgent work, `PM#`, or to open/close/update a task.

1. **Spec bắt buộc** — What / Why / Acceptance must be clear (user text, `pm_task_get` Remark, or draft Spec).
2. List first: `pm_task_get({ id, children: true })` khi đã biết cha; không thì `pm_task_list({ IDParent })` hoặc `Keyword`. Create với `pm_task_upsert` khi **get/list đúng param** xác nhận chưa có. Spec goes in Remark.
3. Unclear scope → ask once.
4. Pure knowledge Q&A with no deliverable → answer, do not create a task.

## Schedule fields (required on create)

Every `pm_task_upsert` **create** for Task/Todo/Milestone must set these **5** datetimes (UI schedule):

| Field | Meaning |
|-------|---------|
| `StartDate` | Actual start |
| `EndDate` | Actual end (on create may equal plan end; set real finish when Done) |
| `StartDatePlan` | Planned start |
| `EndDatePlan` | Planned end — drives urgent triage |
| `Deadline` | Deadline (usually = `EndDatePlan` unless tighter) |

ISO local like `2026-12-18T21:00:00`. If user did not give dates: start = now; end/deadline = now + (Priority 1→1d, 2→3d, else 7d). MCP create defaults fill blanks; agents still pass them explicitly. Never leave `EndDatePlan`/`Deadline` null on open work. Top-level `Deadline` trên `pm_task_upsert` dùng được.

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
| `status` | `pm_task_upsert({ Id, Status, Progress, IsOpen })` — chỉ field đổi; Status thuộc 5 mã space; FE Done (`Status=Done`) only after UX gate; đọc `item` trả về |
| `report` | `get` epic + `children:true` (compact) → gaps vs Acceptance |

Examples: “Hôm nay gấp?” → `triage`→`dispatch`. “Tạo task form X” → `clarify`→`commit-spec`→`breakdown`→`dispatch`→`status`.

## MCP call modes (single vs batch)

Hai mode gọi `pm_task_*`. **Không** song song nhiều upsert. Mode mặc định = single; chuỗi folder/move/update/delete → **một** `pm_task_batch` (tool MCP thật trong `ART-ERP-MCP`).

| Mode | Tool | Khi nào |
|------|------|---------|
| `single` (mặc định) | `pm_task_list` / `pm_task_get` / `pm_task_upsert` | Một thao tác: list, get Spec, tạo/sửa 1 task |
| `batch` (server) | **`pm_task_batch`** | Nhiều thao tác cấu trúc trong **một** lần gọi MCP |

`pm_task_batch` `update_task` cùng đường patch với `pm_task_upsert` — **không** thay upsert cho một lần sửa status.

### `pm_task_batch` (server)

- Input: `{ ops: [...], rateLimitBackoffMs?: 1500 }` — ops chạy **tuần tự** trong process MCP; op sau chỉ sau khi op trước xong.
- Fail-fast: op lỗi → dừng; trả `ok:false`, `stoppedAt`, `results` (đã làm + lỗi).
- Rate-limit (429): **một** backoff + **một** retry cho đúng op đó — không loop.
- `create_folder` / `create_task` có thể `ref: "p0"`; op sau dùng `IDParent: "$p0"`.
- `move_task`: `Id` hoặc `Ids: [142,…,149]` (server vẫn move từng Id tuần tự).
- `delete`: mặc định soft (`Closed` + `IsOpen=false` + rename `[Đã xóa]`); `hard:true` = HTTP DELETE. `IsDeleted` qua Put có thể bị BE bỏ qua.
- Giữ nguyên tool đơn lẻ — đừng giả batch bằng nhiều `pm_task_upsert` song song.

### Ops

| `op` | Ý |
|------|---|
| `create_folder` | Tạo Folder (+ optional `ref`, `IDParent`, schedule, Remark) |
| `create_task` | Tạo Task/Todo… (+ SubType, Remark, Priority, `ref`) |
| `move_task` | Đổi `IDParent` (`Id` hoặc `Ids[]`) |
| `update_task` | Patch field theo `Id` (chỉ field đổi) |
| `delete` | Soft (default) hoặc `hard:true` |

### Example — một `pm_task_batch`

```json
{
  "ops": [
    { "op": "create_folder", "Name": "CRM P0", "IDParent": 141, "ref": "p0" },
    { "op": "move_task", "Ids": [142, 143, 144, 145, 146, 147, 148, 149], "IDParent": "$p0" },
    { "op": "create_folder", "Name": "CRM P1", "IDParent": 141, "ref": "p1" },
    { "op": "move_task", "Ids": [152, 154], "IDParent": "$p1" },
    { "op": "create_folder", "Name": "CRM P2", "IDParent": 141, "ref": "p2" },
    { "op": "move_task", "Ids": [155, 156], "IDParent": "$p2" },
    { "op": "delete", "Id": 151 }
  ]
}
```

Sau batch: `pm_task_list({ IDParent: 141 })` để verify (list/get vẫn dùng tool đơn).

**Single (một việc):** tạo CRM-09 → `pm_task_upsert` thôi, không cần batch. Đóng 1 task → `pm_task_upsert` với `Id` + field đổi.

## Human gates

1. After clarify — no create until confirm (unless user already gave clear Spec + “làm đi”).  
2. Spec (Acceptance) known before Feature/Chore/Spike upsert and before code.  
3. When the user asked for task work, finish intake before changing the task tree.  
4. FE Done only after UX acceptance.  
5. Unclear scope → ask; never skip Spec + PM for “check giúp” deliverables.

## Token rules

- List compact (không Remark / CreatedBy / audit dates). Get 1 task mới có Remark + lịch.  
- Cap dispatch ≤5; stop on MCP 401 / reconnect (báo user reconnect MCP).  
- Chuỗi folder/move/update/delete → một `pm_task_batch` (server tuần tự + fail-fast + 1 rate-limit backoff).  
- TodoWrite = `PM#123 …` mirror only.  
- `.cursor/plans` = temporary bridge — prefer PM after commit-spec.
