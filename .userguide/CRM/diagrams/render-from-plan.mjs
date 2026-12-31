#!/usr/bin/env node
/** Render plan Mermaid → SVG bằng đúng Pele renderer của Cursor Plan. */
import fs from "fs";
import path from "path";
import { createRequire } from "module";
const require = createRequire(import.meta.url);
const r = require("/Applications/Cursor.app/Contents/Resources/app/molten/dist/engine/mermaid-renderers.cjs");
const render = await r.MERMAID_RENDERER_LOADERS.pele();
const plan = fs.readFileSync("/Users/hungvq/.cursor/plans/contract_sync_platform_a49fc99b.plan.md", "utf8");
const domain = plan.slice(plan.indexOf("### 1. Main"), plan.indexOf("## Gap schema"));
const blocks = [...domain.matchAll(/```mermaid\n([\s\S]*?)```/g)].map((m) => m[1]);
const names = ["01-main","02-quotation","03-hall","04-contract","05-saleorder","06-payment"];
const outDir = path.dirname(new URL(import.meta.url).pathname);
for (let i = 0; i < names.length; i++) {
  fs.writeFileSync(path.join(outDir, names[i] + ".svg"), await render(blocks[i], {}));
  console.log("wrote", names[i]);
}
