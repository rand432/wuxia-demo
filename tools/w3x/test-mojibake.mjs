
import { fixText } from "./mojibake.mjs";
import fs from "node:fs";
for (const s of ["涓у案绂佸尯 6.0.0", "鐜╁ 2", "鍧堅csshx@tom.com", "寮€濮�", "玩家 2", "正常中文文本"]) console.log(JSON.stringify(s), "->", JSON.stringify(fixText(s)));
const buf = fs.readFileSync("D:\\1\\wuxia-demo\\w3x-out\\test-zombie\\files\\war3map.wts");
const txt = new TextDecoder("utf-8").decode(buf);
const strs = [...txt.matchAll(/^STRING (\d+)\r?\n\{\r?\n([\s\S]*?)\r?\n\}/gm)];
let fixed = 0; const sample = [];
for (const m of strs) { const f = fixText(m[2]); if (f !== m[2]) { fixed++; if (sample.length < 10) sample.push(m[1] + ": " + JSON.stringify(f.slice(0, 26))); } }
console.log("wts total:", strs.length, "| fixed:", fixed);
console.log(sample.join("\n"));
