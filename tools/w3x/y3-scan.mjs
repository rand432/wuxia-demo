
import fs from "node:fs";
import path from "node:path";
const base = "D:\\kkduizhan\\Games\\y3\\2.0\\game";
// 1. map_file_dict
try { console.log("map_file_dict:", fs.readFileSync(path.join(base, "LocalData\\etc\\map_file_dict")).toString("utf8")); } catch (e) { console.log("dict err", e.message); }
// 2. top-level dirs
for (const d of ["LocalData", "LocalData\\Patch", "LocalData\\Cache"]) {
  try { console.log("\n== " + d + " =="); console.log(fs.readdirSync(path.join(base, d)).slice(0, 30).join(" | ")); } catch {}
}
// 3. recent large files anywhere under base (last 2 days)
const cutoff = Date.now() - 48 * 3600 * 1000;
const out = [];
function walk(d, depth) {
  if (depth > 6) return;
  let ents = [];
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const f = path.join(d, e.name);
    try {
      const st = fs.lstatSync(f);
      if (st.isSymbolicLink()) continue;
      if (e.isDirectory()) walk(f, depth + 1);
      else if (st.mtime.getTime() > cutoff && st.size > 100 * 1024) out.push({ f, s: st.size, m: st.mtime, ext: path.extname(e.name) });
    } catch {}
  }
}
walk(base, 0);
out.sort((a, b) => b.m - a.m);
console.log("\nrecent big files (48h):", out.length);
for (const x of out.slice(0, 30)) console.log("  " + x.m.toISOString().slice(0, 16), "|", String(x.s).padStart(10), "|", x.ext, "|", x.f);
