
import fs from "node:fs";
import path from "node:path";
const roots = ["C:\\Users\\zq300\\Downloads", "C:\\Users\\zq300\\Desktop", "C:\\Users\\zq300\\Documents\\Tencent Files", "D:\\360安全浏览器下载", "D:\\game"];
const found = [];
function walk(d, depth) {
  if (depth > 6) return;
  let ents;
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const f = path.join(d, e.name);
    try {
      const st = fs.lstatSync(f);
      if (st.isSymbolicLink()) continue;
      if (e.isDirectory()) walk(f, depth + 1);
      else if (/\.(w3x|w3m)$/i.test(e.name)) found.push({ f, size: st.size, mtime: st.mtime.toISOString().slice(0, 16) });
    } catch {}
  }
}
for (const r of roots) { try { if (fs.existsSync(r)) walk(r, 0); } catch {} }
found.sort((a, b) => b.mtime.localeCompare(a.mtime));
console.log(JSON.stringify(found.slice(0, 10), null, 1));
console.log("count:", found.length);
