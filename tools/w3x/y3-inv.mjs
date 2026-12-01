
import fs from "node:fs";
import path from "node:path";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
// size per top-level entry
const ents = fs.readdirSync(root, { withFileTypes: true });
const rows = [];
function sizeOf(p) {
  let total = 0, count = 0;
  const st = fs.statSync(p);
  if (st.isFile()) return { total: st.size, count: 1 };
  for (const e of fs.readdirSync(p, { withFileTypes: true })) {
    const r = sizeOf(path.join(p, e.name));
    total += r.total; count += r.count;
  }
  return { total, count };
}
for (const e of ents) {
  const p = path.join(root, e.name);
  const r = sizeOf(p);
  rows.push({ name: e.name + (e.isDirectory() ? "/" : ""), kb: Math.round(r.total / 1024), files: r.count });
}
rows.sort((a, b) => b.kb - a.kb);
console.log("top-level entries (by size):");
for (const r of rows) console.log("  " + String(r.kb).padStart(8) + " KB  " + String(r.files).padStart(5) + " files  " + r.name);
// grep for name/author in small text-ish files
const needles = ["汪星人", "奇妙旅途", "犬走花", "重生"];
let hits = 0;
function walk(d, depth) {
  if (depth > 4 || hits > 12) return;
  let list = [];
  try { list = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of list) {
    const p = path.join(d, e.name);
    try {
      const st = fs.statSync(p);
      if (e.isDirectory()) walk(p, depth + 1);
      else if (st.size < 8 * 1024 * 1024) {
        const buf = fs.readFileSync(p);
        for (const enc of ["utf-8", "gbk"]) {
          let txt;
          try { txt = new TextDecoder(enc).decode(buf); } catch { continue; }
          const kw = needles.find(n2 => txt.includes(n2));
          if (kw) { hits++; console.log("HIT", kw, "|", path.relative(root, p), "|", txt.slice(Math.max(0, txt.indexOf(kw) - 60), txt.indexOf(kw) + 80).replace(/[\x00-\x1f]/g, " ")); break; }
        }
      }
    } catch {}
  }
}
walk(root, 0);
console.log("name hits:", hits);
