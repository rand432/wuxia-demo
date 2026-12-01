
import fs from "node:fs";
import { parseWts } from "./mpq.mjs";
const p = "D:\\1\\wuxia-demo\\w3x-out\\test-zombie\\files\\war3map.wts";
const buf = fs.readFileSync(p);
const wts = parseWts(buf);
console.log("wts bytes:", buf.length, "| entries:", wts.size);
const keys = [...wts.keys()].map(Number).sort((a,b)=>a-b).slice(0, 20);
for (const k of keys) console.log("  TRIGSTR_" + k + " =", JSON.stringify(String(wts.get(String(k))).slice(0, 60)));
// how many contain CJK
let cjkCount = 0;
for (const v of wts.values()) if (/[\u4e00-\u9fff]/.test(v)) cjkCount++;
console.log("entries with CJK:", cjkCount);
