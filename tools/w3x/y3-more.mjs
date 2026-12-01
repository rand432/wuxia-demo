
import fs from "node:fs";
import path from "node:path";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
// 1. maps dir
const mp = path.join(root, "maps");
function walk(d, depth, out) {
  if (depth > 3) return;
  let ents = [];
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) { const p = path.join(d, e.name); try { const st = fs.statSync(p); if (e.isDirectory()) walk(p, depth + 1, out); else out.push({ p, s: st.size }); } catch {} }
}
let lv = [];
walk(mp, 0, lv);
console.log("maps/ files:", lv.length);
for (const f of lv.sort((a, b) => b.s - a.s).slice(0, 15)) console.log("  " + String(f.s).padStart(10) + "  " + path.relative(mp, f.p));
// 2. 布洛尼亚
const bl = path.join(root, "custom", "布洛尼亚");
let bf = [];
walk(bl, 0, bf);
console.log("\n布洛尼亚 files:", bf.length);
for (const f of bf.slice(0, 20)) console.log("  " + String(f.s).padStart(10) + "  " + path.relative(bl, f.p));
// 3. file_info head + keywords
const fi = fs.readFileSync(path.join(root, "custom", "file_info.txt"), "utf8");
console.log("\nfile_info head:", JSON.stringify(fi.slice(0, 300)));
for (const kw of ["lua", "抽卡", "卡牌", "词条", "装备", "天赋", "BOSS", "波"]) {
  const n = fi.split(kw).length - 1;
  if (n) console.log("  kw " + kw + " x" + n);
}
