
import fs from "node:fs";
import path from "node:path";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
const ui = path.join(root, "custom", "UIScript");
function walk(d, depth, out) {
  if (depth > 4) return;
  let ents = [];
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const p = path.join(d, e.name);
    try { const st = fs.statSync(p); if (e.isDirectory()) walk(p, depth + 1, out); else out.push({ p, s: st.size }); } catch {}
  }
}
const files = [];
walk(ui, 0, files);
console.log("UIScript files:", files.length);
for (const f of files.sort((a, b) => b.s - a.s).slice(0, 25)) console.log("  " + String(f.s).padStart(9) + "  " + path.relative(ui, f.p));
// lua logs
const logs = fs.readdirSync(path.join(root, "custom")).filter(x => /^lua_player/.test(x));
for (const lg of logs) {
  const p = path.join(root, "custom", lg);
  const buf = fs.readFileSync(p);
  const txt = buf.toString("utf8");
  console.log("\n== " + lg + " (" + buf.length + "B) ==");
  console.log(txt.split(/\r?\n/).slice(0, 6).join("\n").slice(0, 600));
  for (const kw of ["抽", "卡牌", "词条", "波", "BOSS", "难度", "金币", "装备", "天赋", "羁绊", "关卡"]) {
    const n = txt.split(kw).length - 1;
    if (n) console.log("  kw " + kw + " x" + n);
  }
}
