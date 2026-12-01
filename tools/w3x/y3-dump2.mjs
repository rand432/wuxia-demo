
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
const outDir = "D:\\1\\wuxia-demo\\w3x-out\\y3-212630";
fs.mkdirSync(path.join(outDir, "json"), { recursive: true });
function decode(buf) {
  if (buf.length > 4 && buf[0] === 0x28 && buf[1] === 0xb5 && buf[2] === 0x2f && buf[3] === 0xfd) {
    try { return { kind: "zstd", data: zlib.zstdDecompressSync(buf) }; } catch {}
  }
  if (buf.length > 2 && buf[0] === 0x78) {
    for (const fn of ["inflateSync", "inflateRawSync"]) { try { return { kind: fn, data: zlib[fn](buf) }; } catch {} }
  }
  return null;
}
const results = [];
for (const e of fs.readdirSync(root, { withFileTypes: true })) {
  if (e.isDirectory()) continue;
  const buf = fs.readFileSync(path.join(root, e.name));
  const r = decode(buf);
  if (!r) { results.push({ name: e.name, size: buf.length, ok: false }); continue; }
  const s = r.data.toString("utf8");
  const i1 = s.indexOf("{"), i2 = s.indexOf("[");
  const start = i1 < 0 ? i2 : (i2 < 0 ? i1 : Math.min(i1, i2));
  let obj = null;
  if (start >= 0 && start < 8) { try { obj = JSON.parse(s.slice(start)); } catch {} }
  if (obj) {
    fs.writeFileSync(path.join(outDir, "json", e.name + ".json"), JSON.stringify(obj, null, 1), "utf8");
    results.push({ name: e.name, size: buf.length, decoded: r.data.length, kind: r.kind, json: true, keys: Object.keys(obj).slice(0, 8), count: Array.isArray(obj) ? obj.length : Object.keys(obj).length });
  } else {
    fs.writeFileSync(path.join(outDir, "json", e.name + ".bin"), r.data);
    results.push({ name: e.name, size: buf.length, decoded: r.data.length, kind: r.kind, json: false });
  }
}
for (const r of results) console.log((r.name + "").padEnd(22), "|", String(r.size).padStart(7), "->", String(r.decoded || "-").padStart(7), "|", (r.json ? "JSON(" + r.count + ")" : "bin").padEnd(12), "|", (r.keys || []).join(","));
fs.writeFileSync(path.join(outDir, "decode-index.json"), JSON.stringify(results, null, 1), "utf8");
