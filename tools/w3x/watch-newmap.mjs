
import fs from "node:fs";
import path from "node:path";
import { MPQ, parseW3i, parseWts, resolveTrigStrings } from "./mpq.mjs";

const dirs = ["D:\\1\\魔兽争霸3冰封王座\\Maps\\dz\\rpg", "C:\\Users\\zq300\\Downloads", "D:\\1\\wuxia-demo\\refs"];
const known = new Map();
function scanDir(d) {
  const out = [];
  try { for (const e of fs.readdirSync(d)) { if (!/\.(w3x|w3m)$/i.test(e)) continue; const f = path.join(d, e); try { out.push({ f, m: fs.statSync(f).mtimeMs, s: fs.statSync(f).size }); } catch {} } } catch {}
  return out;
}
for (const d of dirs) for (const x of scanDir(d)) known.set(x.f, x.m + ":" + x.s);
console.log("watch start", new Date().toISOString(), "| baseline files:", known.size);
const deadline = Date.now() + 150 * 60 * 1000;
let found = null;
while (Date.now() < deadline && !found) {
  await new Promise(r => setTimeout(r, 20000));
  for (const d of dirs) {
    for (const x of scanDir(d)) {
      const key = x.m + ":" + x.s;
      if (known.get(x.f) === key) continue;
      known.set(x.f, key);
      if (x.s < 50000) continue;
      let name = "?", author = "?";
      let mm;
      try {
        mm = new MPQ(x.f);
        const info = parseW3i(mm.readFile("war3map.w3i"));
        let wts = new Map();
        if (info && /TRIGSTR/.test((info.name || "") + (info.author || ""))) { try { const b = mm.readFile("war3map.wts"); if (b) wts = parseWts(b); } catch {} }
        if (info) { name = resolveTrigStrings(info.name || "", wts); author = resolveTrigStrings(info.author || "", wts); }
      } catch (e) { name = "<读取失败:" + e.message + ">"; }
      finally { try { mm && mm.close(); } catch {} }
      found = { file: x.f, name, author, size: x.s };
      break;
    }
    if (found) break;
  }
}
console.log(found ? "NEW_MAP_FOUND " + JSON.stringify(found) : "TIMEOUT: 150 分钟内没有新地图文件");
