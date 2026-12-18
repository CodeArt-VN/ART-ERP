---
name: fe-module-service
description: >-
  Creates ART-ERP-FE MODULE CustomAPI services under pages/<MODULE>/.services as
  XXXService extends XXXProvider with runAction. Use when adding a .service.ts,
  moving commonService.connect off a page/modal, wiring CustomAPI, pageProvider
  inject, or fixing "is not a function" / apiPath mutation after GenCode.
---

# FE MODULE `.services` (CustomAPI)

Read project rule `fe-gencode-api` first. This skill is the **how** for `pages/<MODULE>/.services/*.service.ts` — not page UI (that is `new-fe-crud-page`).

## Decide before writing

| Need | Do |
| --- | --- |
| CRUD / approve / submit / disapprove / cancel only | Inject GenCode `{Name}Provider` — **no** Service file |
| Extra HTTP on that same resource | `XXXService extends XXXProvider` + method via `this.runAction` |
| Path is **not** GenCode `MODULE/Resource` (e.g. `BI/Schema/...`) | Thin `@Injectable` with `CommonService` + relative `connect` — still under `pages/<MODULE>/.services/` |
| Resource missing from GenCode | Stop → EDMX + GenCode (`new-be-custom-api`). Do not invent providers |

Canonical samples: `pages/CRM/.services/contact.service.ts`, `pages/SALE/.services/sale-quotation.service.ts`, `pages/BI/.services/bi-schema.service.ts`.

## Shape (GenCode resource)

```ts
import { Injectable } from '@angular/core';
import { CRM_ContactProvider } from 'src/app/services/static/services.service';

@Injectable({ providedIn: 'root' })
export class CRM_ContactService extends CRM_ContactProvider {
	findDuplicates(query: { FindBy: string; IgnoredBranch?: boolean }) {
		return this.runAction('GET', 'FindDuplicates', query);
	}

	merge(payload: any) {
		return this.runAction('POST', 'Merge', payload);
	}
}
```

Rules:

- **No constructor** when extending a Provider — Angular injects `CommonService` via the Provider ctor.
- `providedIn: 'root'`.
- One class per resource; file `kebab-name.service.ts` next to siblings in that MODULE.
- Method name = what the **page already calls** (or rename page + service together). Never leave a page calling a method the Service does not define.
- Prefer `this.runAction(method, 'Action' | 'Action/', data)` — builds `MODULE/Resource/Action` from `resourceKey`, returns **Promise** (`.toPromise()` inside `exService`).
- Upload/download: `this.commonService.import` / `.export` with a **local** `{ postImport|getExport: { method, url: () => '…' } }` object — never assign onto `this.apiPath`.

## Shape (non-GenCode helper)

```ts
import { Injectable } from '@angular/core';
import { CommonService } from 'src/app/services/core/common.service';

@Injectable({ providedIn: 'root' })
export class BI_SchemaService {
	constructor(public commonService: CommonService) {}

	getSchemaByCode(query: { Code: string; Type?: string }) {
		return this.commonService.connect('GET', 'BI/Schema/GetSchemaByCode', query).toPromise();
	}
}
```

Match caller contract: if page `await`s → Promise (`.toPromise()`); if page `.subscribe`s → return Observable from `connect` without unwrap. Do not mix both styles on the same method.

## Page / modal wiring

- Inject `XXXService` as `pageProvider` (or a named field) — **value** import, never `import type`.
- Cross-module: prefer `src/app/pages/OTHER/.services/….service` absolute path.
- Delete every page/modal `commonService.connect` / `apiPath.*.url =` for that action after the method exists.
- Do not keep a parallel Provider inject for the same resource on the same page unless both are truly needed.

## Must not (code tào lao)

- Empty `XXXService extends XXXProvider {}` “for later” while the page still `connect`s.
- Method stub that `throw`s / returns `null` / wrong verb or path.
- `runAction` with a full URL or `ApiSetting.apiDomain` — path is relative action only (`'Sign'`, `'ChangeStatus/'`).
- Mutate `this.apiPath`, `pageProvider.apiPath`, or any shared map (singleton leak).
- Hand-edit GenCode: `api-list.ts`, `services.service.ts`, `model-list-interface.ts`.
- Overlay CustomAPI on `APIList` / `global-variable.ts`.
- One-shot migration scripts (`refactor-*.py`, `rewrite-*.mjs`) committed under `scripts/` or `spec/`.
- Fake local CRUD stack / invented `APIList.NewKey`.
- Put HTTP helpers in the page class, modal TS, or random `services/custom/` when they belong on the MODULE Service.
- Alias spam (`getLoyaltyPoint` → `loyaltyPoint`) unless a live caller still needs the old name — then delete the alias once callers are updated.

## Checklist before done

- [ ] Provider exists in GenCode **or** helper is intentionally non-GenCode
- [ ] Every page/modal call site method exists on the Service (rg the name)
- [ ] Zero new `connect` / `apiPath` mutation on that page for moved actions
- [ ] `providedIn: 'root'`; no broken ctor on Provider subclass
- [ ] Colocate `*.service.spec.ts` for non-trivial methods; run headless ng test for that file
- [ ] No junk scripts left in the tree
