
import fs from "node:fs";
import path from "node:path";
import { MPQ, parseW3i, parseWts, resolveTrigStrings, decodeText } from "./mpq.mjs";
const dir = "D:\\1\\魔兽争霸3冰封王座\\Maps\\dz\\rpg";
const files = fs.readdirSync(dir, { withFileTypes: true })
  .filter(e => e.isFile() && /\.(w3x|w3m)$/i.test(e.name))
  .map(e => ({ name: e.name, full: path.join(dir, e.name), mtime: fs.statSync(path.join(dir, e.name)).mtime }))
  .sort((a, b) => b.mtime - a.mtime)
  .slice(0, 8);
for (const f of files) {
  let m;
  try {
    m = new MPQ(f.full);
    const info = parseW3i(m.readFile("war3map.w3i"));
    let wts = new Map();
    if (info && /TRIGSTR/.test((info.name || "") + (info.author || ""))) {
      try { const b = m.readFile("war3map.wts"); if (b) wts = parseWts(b); } catch {}
    }
    console.log(f.mtime.toISOString().slice(0, 16), "|", String(fs.statSync(f.full).size).padStart(10), "|", (info ? resolveTrigStrings(info.name, wts) : "<none>"), "| 作者:", (info ? resolveTrigStrings(info.author || "", wts) : "-"), "|", f.name);
  } catch (e) {
    console.log(f.mtime.toISOString().slice(0, 16), "| ERR", e.message, "|", f.name);
  } finally { try { m && m.close(); } catch {} }
}
