
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
const outDir = "D:\\1\\wuxia-demo\\w3x-out\\y3-212630";
fs.mkdirSync(path.join(outDir, "json"), { recursive: true });
function decode(buf) {
  if (buf.length > 4 && buf[0] === 0x28 && buf[1] === 0xb5 && buf[2] === 0x2f && buf[3] === 0xfd) {
    try { return { kind: "zstd", data: zlib.zstdDecompressSync(buf) }; } catch (e) { return null; }
  }
  if (buf.length > 2 && buf[0] === 0x78) {
    for (const fn of ["inflateSync", "inflateRawSync"]) { try { return { kind: fn, data: zlib[fn](buf) }; } catch {} }
  }
  return null;
}
const results = [];
for (const e of fs.readdirSync(root, { withFileTypes: true })) {
  if (e.isDirectory()) continue;
  const p = path.join(root, e.name);
  const buf = fs.readFileSync(p);
  const r = decode(buf);
  if (!r) { results.push({ name: e.name, size: buf.length, ok: false }); continue; }
  let isJson = false, obj = null;
  try { obj = JSON.parse(r.data.toString("utf8")); isJson = true; } catch {}
  fs.writeFileSync(path.join(outDir, "json", e.name + ".json"), isJson ? JSON.stringify(obj, null, 1) : r.data);
  results.push({ name: e.name, size: buf.length, decoded: r.data.length, kind: r.kind, json: isJson, topKeys: isJson && obj && typeof obj === "object" ? Object.keys(obj).slice(0, 8) : null });
}
for (const r of results) console.log((r.name + "").padEnd(24), "|", String(r.size).padStart(7), "->", String(r.decoded || "-").padStart(7), "|", (r.kind || "raw").padEnd(12), "|", r.json ? "JSON" : "bin", "|", (r.topKeys || []).join(","));
fs.writeFileSync(path.join(outDir, "decode-index.json"), JSON.stringify(results, null, 1), "utf8");
