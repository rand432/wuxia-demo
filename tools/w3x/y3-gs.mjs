
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
// 1. global_script container
const gs = fs.readFileSync(path.join(root, "global_script"));
console.log("global_script size:", gs.length, "head:", gs.subarray(0, 40).toString("hex"));
// format guess: u8 type? u16 len? then name, then blob
let p = 1;
const nameLen = gs.readUInt16BE(0);
console.log("stated len:", nameLen, "name:", gs.subarray(2, 2 + nameLen).toString("utf8"));
p = 2 + nameLen;
console.log("next bytes:", gs.subarray(p, p + 8).toString("hex"));
// try zstd at p+2
for (const off of [p, p + 1, p + 2, p + 4]) {
  if (gs[off] === 0x28 && gs[off + 1] === 0xb5 && gs[off + 2] === 0x2f && gs[off + 3] === 0xfd) {
    try { const d = zlib.zstdDecompressSync(gs.subarray(off)); console.log("zstd at", off, "->", d.length, "bytes:", JSON.stringify(d.toString("utf8").slice(0, 300))); } catch (e) { console.log("zstd fail", e.message); }
  }
}
// 2. custom structure
const custom = path.join(root, "custom");
const ents = fs.readdirSync(custom, { withFileTypes: true });
console.log("\ncustom entries:", ents.length);
for (const e of ents.slice(0, 40)) {
  const p2 = path.join(custom, e.name);
  try { const st = fs.statSync(p2); console.log("  " + (e.isDirectory() ? "D" : "F") + " " + String(st.size).padStart(10) + "  " + e.name); } catch {}
}
