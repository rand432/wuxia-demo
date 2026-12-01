
import fs from "node:fs";
import path from "node:path";
const roots = ["D:\\1\\魔兽争霸3冰封王座", "D:\\kkduizhan", "C:\\Users\\zq300\\Downloads", "C:\\Users\\zq300\\Documents\\Tencent Files"];
const found = [];
const cutoff = Date.now() - 6 * 3600 * 1000;
function walk(d, depth) {
  if (depth > 7) return;
  let ents;
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const f = path.join(d, e.name);
    try {
      const st = fs.lstatSync(f);
      if (st.isSymbolicLink()) continue;
      if (e.isDirectory()) walk(f, depth + 1);
      else if (st.mtime.getTime() > cutoff || /\.(downloading|tmp|part)$/i.test(e.name) || /汪|奇妙|重生/.test(e.name)) {
        found.push({ f, size: st.size, mtime: st.mtime.toISOString().slice(0, 16), partial: /\.(downloading|tmp|part)$/i.test(e.name) });
      }
    } catch {}
  }
}
for (const r of roots) { try { if (fs.existsSync(r)) walk(r, 0); } catch {} }
found.sort((a, b) => b.mtime.localeCompare(a.mtime));
console.log("recent/partial/name-hit files:", found.length);
for (const x of found.slice(0, 20)) console.log("  " + x.mtime, "|", x.size, "|", x.f, x.partial ? "[partial]" : "");
