
import fs from "node:fs";
import path from "node:path";
const dir = "D:\\1\\魔兽争霸3冰封王座\\Maps\\dz\\rpg";
const all = fs.readdirSync(dir).filter(e => /\.(w3x|w3m)$/i.test(e)).map(e => {
  const f = path.join(dir, e);
  const st = fs.statSync(f);
  return { e, s: st.size, m: st.mtime };
}).sort((a, b) => b.m - a.m).slice(0, 10);
for (const x of all) console.log(x.m.toISOString().slice(0, 16), "|", String(x.s).padStart(10), "|", x.e);
const cutoff = Date.now() - 4 * 3600 * 1000;
console.log("--- files modified in last 4h under Maps ---");
function walk(d, depth) {
  if (depth > 6) return;
  let ents = [];
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const en of ents) {
    const f = path.join(d, en.name);
    try { const st = fs.statSync(f); if (en.isDirectory()) walk(f, depth + 1); else if (st.mtime.getTime() > cutoff) console.log("  " + st.mtime.toISOString().slice(0, 16), "|", st.size, "|", f); } catch {}
  }
}
walk("D:\\1\\魔兽争霸3冰封王座", 0);
