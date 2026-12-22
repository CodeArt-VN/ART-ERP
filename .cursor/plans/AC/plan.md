---
name: Accounting Module Plan
overview: "Module Kế toán ART-ERP (SAP B1-inspired): vòng giao tiếp bắt buộc Nghiệp vụ→Flow→Forms→Prototype FE→BE/FE+test→UAT→Hướng dẫn sử dụng; gồm GL, AR, AP, CN/DN, ngân hàng/đối soát, ngân sách; AI chủ động làm, Reminders mirror; production-safe feature flag."
todos:
  - id: orch-bootstrap
    content: "ORCH: task-queue + branch feature/accounting-gl + flags off + seed Reminders ART-AC Accounting"
    status: pending
  - id: ba-nghiep-vu-flow
    content: "BA: Tổng hợp nghiệp vụ (as-is ART + SAP B1, gồm CN/DN + bank recon + budget) → đề xuất flow & chức năng → xin họp G1 confirm"
    status: pending
  - id: gate-g1-flow
    content: "GATE G1 (HARD): Họp trao đổi — anh confirm flow/chức năng (kể cả 3 mảng CN/DN, đối soát, ngân sách) trước khi làm forms"
    status: pending
  - id: ba-forms-chuc-nang
    content: "BA: Danh sách forms + chức năng từng form + draft test cases (gồm CN/DN, bank-reconciliation, budget) → xin họp G2"
    status: pending
  - id: gate-g2-forms
    content: "GATE G2 (HARD): Họp — anh confirm danh sách forms & chức năng trong form"
    status: pending
  - id: fe-prototype
    content: "FE: Prototype màn hình (UI mock / route stub, chưa gắn BE đầy đủ) gồm 3 mảng mới → xin họp G3 demo"
    status: pending
  - id: gate-g3-prototype
    content: "GATE G3 (HARD): Demo prototype FE — anh chốt UI/UX trước khi code BE"
    status: pending
  - id: be-core
    content: "BE: JournalPosting + AccountDetermination + LC/Period flags + hooks AR/AP/Pay/CN-DN (flag off); budget + bank recon services"
    status: pending
  - id: fe-full
    content: "FE: Implement forms thật theo prototype đã chốt + gắn API (kể cả CN/DN, bank-reconciliation, budget)"
    status: pending
  - id: test-unit
    content: "TEST: Unit/integration theo test cases G2; regression AR/AP/Payment; case CN/DN, đối soát, ngân sách vs thực tế"
    status: pending
  - id: gate-g4-uat
    content: "GATE G4 (HARD): UAT demo end-to-end staging — anh confirm nghiệp vụ chạy đúng (kể cả 3 mảng mới)"
    status: pending
  - id: docs-huong-dan
    content: "DOCS: Viết Hướng dẫn sử dụng (+ cập nhật Flow/Forms/Test đã confirm) sau UAT"
    status: pending
  - id: pkg-sap-etl
    content: "SAP: ETL dry-run staging (sau UAT) → xin họp G5 cutover; map ORIN/ORPC + OBGT nếu có"
    status: pending
  - id: gate-g5-cutover
    content: "GATE G5 (HARD): Dry-run SAP → ký TB / lịch cutover"
    status: pending
  - id: gate-g6-golive
    content: "GATE G6 (HARD): Anh lệnh bật AC.AutoPostJournal (pilot/all)"
    status: pending
  - id: pkg-phase2
    content: "Phase2: Inventory GL, Cost Center, Recurring, Year-end, FX reval (sau go-live)"
    status: pending
  - id: orch-watchdog
    content: "ORCH: watchdog resume; sync Reminders; HARD STOP tại mọi gate confirm — xin họp anh"
    status: pending
isProject: false
---

# Module Kế toán ART-ERP — Plan (canonical)

**Path:** [`.cursor/plans/AC/plan.md`](plan.md)  
**Khi execute:** `task-queue.json`, `gates/G#.md`, `docs/` cạnh file này.  
**Reminders:** mirror list `ART-AC Accounting` — anh chỉ xem; em tự sync.

---

## 0. Vòng giao tiếp bắt buộc với anh (Nhà tài trợ)

Em **phải xin họp / trao đổi confirm** ở từng bước dưới đây. **Không** sang bước sau khi chưa có confirm (Go / Adjust). Không “default bỏ qua” các gate HARD.

Ba mảng bổ sung (**Giấy báo có/nợ**, **Đối soát ngân hàng**, **Ngân sách**) đi **cùng vòng HARD STOP** với các chức năng còn lại: BA flow → G1 → Forms → G2 → Prototype → G3 → BE/FE/test → G4 UAT → HDSD. Không làm form/code 3 mảng này trước khi G1/G2/G3 Go.

```mermaid
flowchart TD
  BA1[Tong_hop_nghiep_vu]
  Flow[De_xuat_flow_chuc_nang]
  G1[G1_Hop_confirm_flow]
  Forms[Danh_sach_form_va_chuc_nang]
  G2[G2_Hop_confirm_forms]
  Proto[Prototype_FE]
  G3[G3_Demo_chot_UI]
  BE[Code_BE]
  FE[Code_FE]
  UT[Unit_test_theo_test_cases]
  G4[G4_UAT_demo]
  HD[Huong_dan_su_dung]
  G5[G5_SAP_cutover]
  G6[G6_GoLive_flag]
  BA1 --> Flow --> G1
  G1 -->|Confirm| Forms --> G2
  G2 -->|Confirm| Proto --> G3
  G3 -->|Chot| BE --> FE --> UT --> G4
  G4 -->|Confirm| HD
  HD --> G5 --> G6
```

| Bước | Em làm (chủ động) | Em xin anh | Output sau confirm |
|------|-------------------|------------|-------------------|
| **1. Nghiệp vụ → Flow** | Tổng hợp as-is ART + SAP B1; đề xuất flow gồm GL/AR/AP/**CN-DN**/thu chi/**đối soát**/**ngân sách**/kỳ/báo cáo | **G1 họp confirm** | Flow đã chốt (docs draft) |
| **2. Forms** | Danh sách forms + chức năng từng form + draft test cases, **kể cả 3 mảng mới** | **G2 họp confirm** | Spec forms + test cases baseline |
| **3. Prototype FE** | Prototype UI mọi màn đã chốt G2 (CN/DN, bank-reconciliation, budget nằm trong demo) | **G3 demo → chốt UI** | Prototype approved |
| **4. Code** | BE → FE gắn API → unit/integration theo test cases G2 | (cập nhật Reminders; không họp trừ blocker) | Build staging sẵn UAT |
| **5. UAT** | Demo end-to-end staging, kịch bản gồm CN/DN, đối soát, ngân sách vs thực tế | **G4 UAT confirm** | Nghiệp vụ đạt |
| **6. Hướng dẫn** | Viết Hướng dẫn sử dụng (+ hoàn thiện Flow/Forms/Test đã confirm) | Anh nhận docs | DOCS đủ |
| **7. Cutover / Go-live** | SAP dry-run; checklist flag | **G5** ký cutover; **G6** lệnh bật flag | Prod an toàn |

### Cách xin họp (mỗi gate HARD)

1. Em gửi trước ≥1 ngày: agenda 5 dòng + tài liệu/demo link + câu hỏi đóng (A/B).  
2. Reminder `[AC][G#]` priority high — note “Chờ họp confirm”.  
3. **HARD STOP** task phụ thuộc gate đó; em chỉ làm việc song song không phụ thuộc (vd. chuẩn bị scaffold nhánh, không commit UI chưa chốt).  
4. Biên bản `.cursor/plans/AC/gates/G#.md` sau họp: Go / Adjust / Defer + answers.  
5. Adjust → em sửa deliverable → xin họp lại cùng gate.

**Biên bản mẫu:**

```
Gate: G#
Date / attendees:
Sponsor decision: Go / Adjust / Defer
Answers:
Changes requested:
Next step unlocked:
```

---

## 0.1 Danh sách chức năng chính (theo luồng nghiệp vụ)

Mỗi dòng phải xuất hiện trong tài liệu G1/G2/G3 và đi qua HARD STOP. Form ghi gợi ý — G2 chốt tên/route.

| # | Chức năng | Mô tả ngắn | Form chính |
|---|-----------|------------|------------|
| 1 | Cấu hình tiền tệ | Đặt đồng tiền chính và tỷ giá; chứng từ ngoại tệ quy đổi về nội tệ. | `#/config` AC / `accounting-settings`, `currency`, `exchange-rate` |
| 2 | Danh mục tài khoản (CoA) | Cây tài khoản — nền bút toán, ngân sách và báo cáo. | `general-ledger` |
| 3 | Quy tắc tài khoản tự động | Hệ thống chọn tài khoản khi duyệt hóa đơn / CN-DN / thu chi. | `account-determination` |
| 4 | Thuế GTGT | Mã thuế, thuế suất, tài khoản thuế đầu vào/đầu ra. | `tax-definition` |
| 5 | Kỳ kế toán / số dư đầu kỳ | Chia kỳ, khóa sổ; đưa số dư đầu kỳ vào sổ. | `posting-period`, `opening-balance` |
| 6 | **Ngân sách** | Lập ngân sách theo tài khoản và kỳ; khóa/sửa theo quyền. So sánh thực tế vs ngân sách trên cùng kỳ/tài khoản. | `budget` (mới), `budget-vs-actual` (mới, hoặc tab báo cáo) |
| 7 | Công nợ phải thu (AR) | Hóa đơn bán → khách còn nợ; duyệt xong ghi sổ. | `ar-invoice` |
| 8 | Công nợ phải trả (AP) | Hóa đơn mua → mình còn nợ NCC. | `ap-invoice` |
| 9 | **Giấy báo có / nợ** | Điều chỉnh giảm/tăng công nợ AR hoặc AP (trả hàng, chiết khấu, điều chỉnh thuế) gắn hóa đơn gốc; post tạo JE đảo chiều và cập nhật số còn nợ. | `ar-credit-note`, `ar-debit-note`, `ap-credit-note`, `ap-debit-note` (mới; G2 có thể gộp list theo loại) |
| 10 | Thu chi / ngân hàng | Thu tiền khách, chi tiền NCC, gắn tài khoản ngân hàng. | `incoming-payment`, `outgoing-payment`, `bank-account`, `bank-transaction` |
| 11 | Sổ cái / bút toán | Nhật ký Nợ–Có tay hoặc hệ thống tạo khi post chứng từ; hủy = đảo JE. | `journal-entry` |
| 12 | **Đối soát ngân hàng** | Khớp dòng sao kê với bút toán sổ cái / phiếu thu chi; đánh dấu đã đối soát; số dư sau đối soát khớp sao kê. Tận dụng `bank-statement` / matching hiện có, bổ sung phiên đối soát GL. | `bank-statement`, `bank-transaction`, `statement-matching-criteria`, **`bank-reconciliation`** (mới) |
| 13 | Báo cáo tài chính | Cân đối phát sinh, sổ chi tiết, CĐKT, KQKD, tuổi nợ; P&L/chi phí có thể lọc kèm cột ngân sách. | `trial-balance`, GL report, `balance-sheet`, `profit-loss`, `aging`, `budget-vs-actual` |
| 14 | Đổ số SAP | Mang danh mục, số dư, hóa đơn mở; CN/DN mở và ngân sách nếu G1 chốt mang. | `sap-import` (staging) |

**Phase 2 còn lại (sau go-live, vẫn qua HARD STOP khi mở):** hạch toán kho, trung tâm chi phí, bút toán định kỳ, kết chuyển cuối năm, đánh giá lại tỷ giá.

---

## 1. Quyết định kỹ thuật đã chốt (có thể chỉnh ở G1)

| Quyết định | Default (chờ G1 confirm) |
|------------|--------------------------|
| Tiền tệ | Local + Foreign; MVP SC ≡ LC |
| Posting | AR Approved / AP Posted / **CN-DN Posted** / Payment Paid + Manual JE; Inventory = Phase 2 |
| CN/DN | Trong scope chương trình; G1 chốt bắt buộc go-live hay sóng ngay sau AR/AP. Không để “biến mất” sang backlog mơ hồ. |
| Đối soát ngân hàng | Trong scope; G1 chốt đối soát GL đầy đủ trước go-live hay sau 1 kỳ dùng matching hiện có. |
| Ngân sách | Trong scope; G1 chốt lập ngân sách + báo cáo thực tế vs NS trước go-live hay ngay sau sổ cái ổn. |
| SAP cutover | Masters + OB TB + Open AR/AP; CN/DN mở + budget nếu G1 yêu cầu; không sync realtime |
| Production | Feature flag; flag off = hành vi hiện tại 100% |
| Docs giao anh | Flow, Forms, Chức năng form, Test cases (trong gates); **Hướng dẫn sử dụng sau UAT** |

---

## 2. Autopilot + HARD gate

```mermaid
flowchart TD
  Q[TaskQueue]
  C[Cloud_Agent]
  D[DoD]
  G[HARD_Gate_Hop]
  R[Reminders]
  Q --> C --> D
  D -->|pass_no_gate| Q
  D -->|need_confirm| G
  G -->|anh_Go| Q
  C --> R
```

- Em chủ động làm hết trong phạm vi đã unlock.  
- Gặp gate HARD → **xin họp**, cập nhật Reminders, dừng nhánh phụ thuộc.  
- Reminders = mirror; anh không cần tick để em làm.  
- 3 mảng mới **không** được code lẻ ngoài vòng G1→G4.

Thứ tự unlock: `bootstrap` → BA flow → **G1** → BA forms → **G2** → Prototype → **G3** → BE → FE → Test → **G4** → Hướng dẫn → SAP → **G5** → **G6**.

---

## 3. Production safety

| Loại | Cách |
|------|------|
| P0 form/report mới, prototype (gồm CN/DN, recon, budget) | Feature branch |
| P1 hook approve/pay/receive + post CN/DN | `AC.AutoPostJournal=false` mặc định |
| P2 schema | Additive only (bảng budget, recon session, CN/DN nếu chưa có) |
| P3 SAP import | Staging → G5 → cutover |

Flag off không đụng e-invoice / POS / gateway. Rollback = tắt flag. Form ngân sách/đối soát mới không đổi luồng thu chi hiện tại khi flag off.

---

## 4. Deliverables theo từng gate (chi tiết)

### G1 — Confirm flow & chức năng

**Em mang:**  
- Tóm tắt nghiệp vụ kế toán (ART as-is vs SAP B1).  
- Sơ đồ flow đề xuất: AR/AP/**CN-DN**/Payment/JE/Period/Config LC/**đối soát NH**/**ngân sách**.  
- Danh sách chức năng mục 0.1; G1 chốt sóng go-live vs sóng kế cho 3 mảng mới.  
- Rủi ro production / feature flag.

**Anh confirm:** Scope, thời điểm post JE, LC, Inventory trong/ngoài go-live, cutover open invoice, **CN/DN có bắt buộc trước khi bỏ B1 không**, **đối soát GL có bắt buộc không**, **ngân sách có làm trước go-live không**.

**Docs ghi:** `docs/02-flow-xu-ly.md` (draft → chốt sau G1) — phải có 3 flow: CN/DN, đối soát, ngân sách vs thực tế.

### G2 — Confirm forms & chức năng trong form

**Em mang:**  
- `docs/03-danh-sach-forms.md` — form code, route, mới/cũ, quyền; **bắt buộc có** budget, budget-vs-actual, bank-reconciliation, các form CN/DN.  
- `docs/04-chuc-nang-trong-form.md` — field, nút, rule từng form (CN/DN gắn HĐ gốc; recon khớp sao kê–sổ; budget theo TK/kỳ).  
- `docs/05-test-cases.md` — draft matrix dùng cho unit test + UAT, gồm case 3 mảng mới.

**Anh confirm:** Đủ/thiếu form; đổi tên/menu; bỏ/thêm chức năng.

**Không** bắt đầu prototype ngoài wireframe thô trước Go G2.

### G3 — Demo prototype FE → chốt UI

**Em mang:** Prototype chạy được (Ionic stub / mock), pattern `PageBase`, menu tạm hoặc deep-link.  
**Demo script:** JE, settings LC, tab Accounting, reports, **CN/DN**, **phiên đối soát ngân hàng**, **lập ngân sách + xem thực tế vs NS**.  
**Anh chốt:** Layout, field hiển thị, thao tác chính.

**Sau Go:** mới code BE đầy đủ + FE gắn API theo prototype.

### G4 — UAT demo

**Em mang:** Staging + cờ on (chỉ staging); kịch bản từ test cases G2; so 1–2 bút toán mẫu SAP nếu anh cung cấp. Bắt buộc demo: post CN/DN → số còn nợ đổi; đối soát một sao kê mẫu; nhập ngân sách một kỳ và xem lệch thực tế.  
**Anh confirm:** Đạt / list defect.  
**Sau Go:** viết `docs/01-huong-dan-su-dung.md` (có mục CN/DN, đối soát, ngân sách).

### G5 / G6 — Cutover & go-live

Như mục 8–9 kỹ thuật; bắt buộc lệnh anh.

---

## 5. Packages kỹ thuật (sau khi G3 chốt)

| Package | Nội dung | Unlock sau |
|---------|----------|------------|
| BA-1 | Nghiệp vụ + flow (gồm 3 mảng mới) | bootstrap |
| BA-2 | Forms + chức năng + test cases draft | G1 |
| FE-Proto | Prototype UI toàn bộ form đã chốt G2 | G2 |
| BE-Core | JournalPosting, Determination, Period/LC, hooks AR/AP/Pay/**CN-DN** flag-off | G3 |
| BE-BankRecon | Phiên đối soát GL ↔ sao kê; khớp/bỏ khớp; khóa kỳ đã reconcile | G3 |
| BE-Budget | Ngân sách theo TK + kỳ; thực tế lấy từ JE posted | G3 |
| FE-Full | Forms thật + API | G3 |
| TEST | Unit/integration + regression + case 3 mảng | song song FE-Full |
| DOCS-HD | Hướng dẫn sử dụng | G4 |
| SAP-ETL | Dry-run staging; ORIN/ORPC; OBGT nếu G1 chốt | sau G4 / song song HD |
| Phase2 | Inventory GL, CC, Recurring, Year-end, FX reval | sau G6 hoặc backlog |

---

## 6. Đa tiền tệ & gap (input cho G1)

**As-is:** Currency/Rate có; AR/AP/JE có Currency; Payment thiếu Currency header; chưa `AC.LocalCurrency`. Chưa UI CN/DN, chưa đối soát GL, chưa ngân sách kế toán. Bank statement/transaction/matching đã có nhưng chưa khớp sổ cái.  
**To-be:** LC qua `#/config` segment AC; FC trên chứng từ; JE LC+FC; SC≡LC. Thêm CN/DN, phiên đối soát, ngân sách + báo cáo thực tế vs NS.

```mermaid
flowchart LR
  subgraph have [Da_co]
    COA[COA]
    Period[PostingPeriod]
    AR[AR_AP]
    Pay[Payments]
    BankStmt[Bank_Statement_Txn]
    JESchema[JE_Schema]
  end
  subgraph gap [Gap]
    LocalCfg[LocalCurrency]
    Engine[PostingEngine]
    Det[Determination]
    JEUI[JE_UI]
    CNDN[Credit_Debit_Note]
    Recon[Bank_Recon_GL]
    Budg[Budget_vs_Actual]
    Rpt[Reports]
  end
  AR --> Engine
  Pay --> Engine
  CNDN --> Engine
  Det --> Engine
  Engine --> JESchema
  Engine --> Rpt
  BankStmt --> Recon
  JESchema --> Recon
  COA --> Budg
  JESchema --> Budg
```

---

## 7. Kiến trúc posting (sau G3, flag on lúc UAT staging)

```mermaid
sequenceDiagram
  participant Doc as BusinessDoc
  participant Hook as CustomBS
  participant Flag as FeatureFlag
  participant Det as AccountDetermination
  participant Post as JournalPosting
  participant JE as AC_JournalEntry
  Doc->>Hook: Approve_or_Paid_or_Post_CNDN
  Hook->>Flag: AC.AutoPostJournal
  alt flag_off
    Hook-->>Doc: Legacy_only
  else flag_on
    Hook->>Det: Resolve
    Hook->>Post: PostDocument
    Post->>JE: Balanced_JE
  end
```

**Modify (flag):** `BS_AC_ARInvoice`, `BS_AC_APInvoice`, Incoming/Outgoing Payment, (Phase2) WMS Receipt/Shipping.  
**Mới:** `BS_AC_JournalPosting`, `BS_AC_AccountDetermination`, JournalEntry API/UI, reports, AC config keys, **CN/DN post/reverse**, **bank reconciliation session**, **budget**.

CN/DN khi post (flag on): tạo JE cân, giảm/tăng open AR hoặc AP, gắn hóa đơn gốc; hủy = reverse JE + hoàn open.  
Đối soát: không tạo JE mới trừ khi G2 chốt bút toán phí NH; chủ yếu khớp dòng.  
Ngân sách: không post GL; chỉ lưu số kế hoạch và đọc thực tế từ JE posted.

---

## 8. SAP B1 → ART (cutover — G5)

| SAP | ART | MVP / G1 |
|-----|-----|----------|
| OACT | FINANCE_GeneralLedger | Masters |
| OCRN/ORTT | Currency/ExchangeRate | Masters |
| OACP/OFPR | PostingPeriod | Masters |
| OBGT / budget scenario | Budget ART (bảng mới) | Nếu G1 chốt mang ngân sách |
| OJDT | JournalEntry | Chỉ OB JE |
| OINV/OPCH | AR/AP | Open only |
| ORIN/RIN1, ORPC/RPC1 | CN/DN ART | Open only nếu G1 chốt |
| ORCT/OVPM | Payments | Nếu cần |
| Bank recon B1 | Phiên đối soát ART | Không bắt buộc mang lịch sử; bắt đầu kỳ mới |

Sequence: Freeze → staging masters → dry-run TB → cửa sổ OB+open docs (+ CN/DN mở) → G6 bật flag.

---

## 9. Forms skeleton (chờ G2 chốt chi tiết)

| Form | Mới/Cũ | Ghi chú |
|------|--------|---------|
| `#/config` AC / accounting-settings | Mới | Local Currency, flags |
| general-ledger, posting-period, tax-definition | Cũ | Siết flags |
| currency, exchange-rate | Cũ | |
| budget | **Mới** | Ngân sách theo tài khoản + kỳ |
| budget-vs-actual | **Mới** | Thực tế vs ngân sách |
| journal-entry | Mới | |
| ar/ap-invoice, incoming/outgoing-payment | Cũ | Tab Accounting; Currency payment |
| ar-credit-note, ar-debit-note | **Mới** | Gắn AR invoice gốc |
| ap-credit-note, ap-debit-note | **Mới** | Gắn AP invoice gốc |
| account-determination | Mới/extend | |
| bank-account, bank-transaction, bank-statement, statement-matching-criteria | Cũ | Nền đối soát |
| bank-reconciliation | **Mới** | Phiên khớp sao kê với sổ cái |
| trial-balance, GL, BS, P&L, aging, opening-balance | Mới | |
| sap-import | Mới | Staging only |

SAP Setup ↔ `#/config`: Company Details ≈ `#/config`; CoA/Tax/Period/Currency/Budget = forms riêng; gap Accounting Data (LC) → sau G3.

---

## 10. Reminders mirror

List `ART-AC Accounting`. Prefix `[AC][G1]`…`[AC][G6]`, `[AC][ba-…]`, `[AC][fe-proto]`, `[AC][be-core]`, `[AC][be-cndn]`, `[AC][be-recon]`, `[AC][be-budget]`, …  
ORCH complete khi task/gate Done. Gate HARD mở = “Chờ họp anh”. Source of truth = task-queue + `gates/*.md`.

---

## 11. Definition of Done

- Đã qua **G1→G4** với biên bản Go.  
- Prototype đã chốt (G3) khớp FE.  
- BE/FE + test cases pass; UAT đạt (G4).  
- 3 mảng CN/DN, đối soát, ngân sách: có trong flow/forms đã chốt; nếu G1 đưa vào go-live thì UAT phải pass các case tương ứng; nếu G1 dời sóng sau thì biên bản ghi rõ, không im lặng bỏ.  
- Có Hướng dẫn sử dụng.  
- Flag off prod an toàn; G6 mới bật theo lệnh anh.  
- Reminders đồng bộ.

---

## 12. Khi anh lệnh execute

1. Bootstrap queue + branch + flags + Reminders.  
2. Chạy **BA nghiệp vụ + đề xuất flow** (gồm CN/DN, đối soát, ngân sách) → **xin họp G1** (không nhảy cóc).  
3. Mỗi gate HARD: em chủ động mời họp + gửi tài liệu trước.  
4. Không bật flag prod / import SAP prod đến G6.
