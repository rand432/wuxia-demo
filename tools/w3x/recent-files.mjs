
import fs from "node:fs";
import path from "node:path";
const roots = ["D:\\kkduizhan", "D:\\1\\魔兽争霸3冰封王座", "C:\\Users\\zq300\\AppData\\Local", "C:\\Users\\zq300\\AppData\\Roaming"];
const cutoff = Date.now() - 6 * 3600 * 1000;
const out = [];
const skip = /node_modules|\\Cache\\|GPUCache|Code Cache|ShaderCache|\\logs?\b/i;
function walk(d, depth) {
  if (depth > 8) return;
  let ents;
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const f = path.join(d, e.name);
    if (skip.test(f)) continue;
    try {
      const st = fs.lstatSync(f);
      if (st.isSymbolicLink()) continue;
      if (e.isDirectory()) walk(f, depth + 1);
      else if (st.mtime.getTime() > cutoff && st.size > 200 * 1024) out.push({ f, s: st.size, m: st.mtime });
    } catch {}
  }
}
for (const r of roots) { try { if (fs.existsSync(r)) walk(r, 0); } catch {} }
out.sort((a, b) => b.m - a.m);
console.log("recent files >200KB (last 6h):", out.length);
for (const x of out.slice(0, 40)) console.log("  " + x.m.toISOString().slice(0, 16), "|", String(x.s).padStart(11), "|", x.f);
