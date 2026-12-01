
import fs from "node:fs";
import path from "node:path";
// A. count maps on disk vs index
const root = "D:\\1\\魔兽争霸3冰封王座\\Maps";
let n = 0; const dirs = {};
function walk(d) {
  let ents;
  try { ents = fs.readdirSync(d, { withFileTypes: true }); } catch { return; }
  for (const e of ents) {
    const f = path.join(d, e.name);
    if (e.isDirectory()) walk(f);
    else if (/\.(w3x|w3m|w3n)$/i.test(e.name)) { n++; const k = path.dirname(f).replace(root, ""); dirs[k] = (dirs[k] || 0) + 1; }
  }
}
walk(root);
console.log("files on disk:", n, JSON.stringify(dirs));
const idx = JSON.parse(fs.readFileSync("D:\\1\\wuxia-demo\\tools\\w3x\\map-index.json", "utf8"));
console.log("index entries:", idx.length, "| with err:", idx.filter(r => r.err).length, "| no w3i:", idx.filter(r => r.w3i == null).length);
// B. grep KK platform + dz ini for 汪
const targets = ["D:\\kkduizhan\\config\\custom\\platform.dat", "D:\\kkduizhan\\config\\platform\\sensitivewords.dat"];
for (const f of targets) {
  try {
    const b = fs.readFileSync(f);
    const s = new TextDecoder("gbk").decode(b);
    for (const kw of ["汪星人", "奇妙旅途"]) {
      let i = s.indexOf(kw);
      let cnt = 0;
      while (i >= 0 && cnt < 3) { console.log(f.split("\\").pop(), "| hit", kw, "@", i, "|", s.slice(Math.max(0, i - 80), i + 80).replace(/[\x00-\x1f]/g, ".")); i = s.indexOf(kw, i + 1); cnt++; }
    }
  } catch (e) { console.log(f, "err", e.message); }
}
try {
  const ini = new TextDecoder("gbk").decode(fs.readFileSync("D:\\1\\魔兽争霸3冰封王座\\Maps\\dz\\rpg\\maps.ini"));
  console.log("maps.ini lines:", ini.split(/\r?\n/).length);
  console.log(ini.split(/\r?\n/).filter(l => /汪|奇妙/.test(l)).join("\n") || "(no 汪 in ini)");
} catch (e) { console.log("ini err", e.message); }
