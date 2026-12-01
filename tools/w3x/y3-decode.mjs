
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
console.log("zstd available:", typeof zlib.zstdDecompressSync);
function decode(buf) {
  const magics = [];
  if (buf.length > 4 && buf[0] === 0x28 && buf[1] === 0xb5 && buf[2] === 0x2f && buf[3] === 0xfd) {
    try { return { kind: "zstd", data: zlib.zstdDecompressSync(buf) }; } catch (e) { return { kind: "zstd-err", err: e.message }; }
  }
  if (buf.length > 2 && buf[0] === 0x78) {
    for (const fn of ["inflateSync", "inflateRawSync"]) {
      try { return { kind: fn, data: zlib[fn](buf) }; } catch {}
    }
  }
  return { kind: "raw", data: buf };
}
for (const n of ["header","setting","attr_data","damage_data","dungeon_info","proj_trigger","trigger_var","rule_data","game_modes","custom_event","jump_word_data","store_all","camp_info","archive_data","archive_table_data","font_data","game_shortcut_data","billboard_data"]) {
  const buf = fs.readFileSync(path.join(root, n));
  const r = decode(buf);
  if (!r.data) { console.log(n, "DECODE FAIL", r.err || r.kind); continue; }
  const txt = r.data.toString("utf8");
  const printable = /^[\x09\x0a\x0d\x20-\x7e\u4e00-\u9fff\{\}\[\]:,"']+$/.test(txt.slice(0, 200)) || txt.trim().startsWith("{") || txt.trim().startsWith("[");
  console.log("\n== " + n + " (" + r.kind + ", " + r.data.length + "B) ==");
  console.log(printable ? txt.slice(0, 700) : "HEX: " + r.data.subarray(0, 64).toString("hex") + " | ASCII: " + r.data.subarray(0, 80).toString("latin1").replace(/[^\x20-\x7e]/g, "."));
}
