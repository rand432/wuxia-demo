
import fs from "node:fs";
import path from "node:path";
const roots = ["D:\\kkduizhan\\log", "D:\\kkduizhan"];
const files = [];
function walk(d, depth) {
  if (depth > 3) return;
  let ents = [];
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const f = path.join(d, e.name);
    try {
      const st = fs.statSync(f);
      if (e.isDirectory()) { if (!/^(Games|config|skins|plugins|res|bin|resources|update)$/i.test(e.name)) walk(f, depth + 1); }
      else if (/\.(log|txt|json|ini|dat)$/i.test(e.name) && st.size < 60 * 1024 * 1024) files.push({ f, mtime: st.mtime.getTime() });
    } catch {}
  }
}
for (const r of roots) walk(r, 0);
files.sort((a, b) => b.mtime - a.mtime);
console.log("log files:", files.length);
const needles = ["汪星人", "奇妙旅途", "重生汪"];
let hits = 0;
for (const { f } of files.slice(0, 60)) {
  let buf;
  try { buf = fs.readFileSync(f); } catch { continue; }
  for (const enc of ["utf-8", "gbk"]) {
    let txt;
    try { txt = new TextDecoder(enc).decode(buf); } catch { continue; }
    for (const kw of needles) {
      const i = txt.indexOf(kw);
      if (i >= 0) {
        hits++;
        console.log("HIT", f, "|", enc, "|", txt.slice(Math.max(0, i - 150), i + 150).replace(/[\x00-\x1f]/g, " "));
        break;
      }
    }
  }
}
console.log("hits:", hits);
// also list log dir names (sessions)
const logRoot = "D:\\kkduizhan\\log";
try { console.log("log sessions:", fs.readdirSync(logRoot).slice(-8).join(" | ")); } catch {}
