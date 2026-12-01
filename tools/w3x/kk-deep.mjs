
import fs from "node:fs";
import path from "node:path";
// 1. Games dirs
const games = "D:\\kkduizhan\\Games";
try { console.log("Games:", fs.readdirSync(games).join(" | ")); } catch (e) { console.log("no Games dir", e.message); }
// 2. files modified after 11-29 in kkduizhan
const cutoff = new Date("2026-11-29T00:00:00").getTime();
const out = [];
const skip = /\\logs?\\|node_modules|\\Cache\\/i;
function walk(d, depth) {
  if (depth > 7) return;
  let ents = [];
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const f = path.join(d, e.name);
    if (skip.test(f)) continue;
    try {
      const st = fs.lstatSync(f);
      if (st.isSymbolicLink()) continue;
      if (e.isDirectory()) walk(f, depth + 1);
      else if (st.mtime.getTime() > cutoff) out.push({ f, s: st.size, m: st.mtime });
    } catch {}
  }
}
walk("D:\\kkduizhan", 0);
out.sort((a, b) => b.m - a.m);
console.log("kkduizhan files modified since 11-29:", out.length);
for (const x of out.slice(0, 25)) console.log("  " + x.m.toISOString().slice(0, 16), "|", String(x.s).padStart(10), "|", x.f);
// 3. grep newest platform log for war3 launch / map path
const logDir = "D:\\kkduizhan\\log\\2026_11_30 22_43_29.966";
for (const f of fs.readdirSync(logDir)) {
  if (!/\.log$/.test(f)) continue;
  const txt = new TextDecoder("gbk").decode(fs.readFileSync(path.join(logDir, f)));
  const hits = [...txt.matchAll(/[^\r\n]{0,80}(\.w3x|Maps\\|war3\.exe|War3\.exe|Maps\/)[^\r\n]{0,80}/gi)].slice(0, 6);
  if (hits.length) { console.log("\n==" + f + "=="); for (const h of hits) console.log("  " + h[0].slice(0, 180)); }
}
