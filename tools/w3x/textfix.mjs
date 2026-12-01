
import fs from "node:fs";

// ---- build GBK encoder map (char -> bytes) via bulk decode ----
let GBK_ENC = null;
function buildGbkEnc() {
  const pairs = [];
  const chunks = [];
  for (let b1 = 0x81; b1 <= 0xfe; b1++) {
    for (let b2 = 0x40; b2 <= 0xfe; b2++) {
      if (b2 === 0x7f) continue;
      chunks.push(b1, b2, 0x0a);
      pairs.push([b1, b2]);
    }
  }
  const dec = new TextDecoder("gbk");
  const txt = dec.decode(Buffer.from(chunks));
  const chars = txt.split("\n");
  const map = new Map();
  for (let i = 0; i < pairs.length && i < chars.length; i++) {
    const c = chars[i];
    if (c && c.length === 1) map.set(c, pairs[i]);
  }
  // single-byte ascii
  for (let b = 0; b < 0x80; b++) map.set(String.fromCharCode(b), [b]);
  return map;
}
function gbkEncode(s, map) {
  const out = [];
  for (const ch of s) {
    const v = map.get(ch);
    if (!v) return null;
    out.push(...v);
  }
  return Buffer.from(out);
}
function validUtf8(buf) {
  try { const s = new TextDecoder("utf-8", { fatal: true }).decode(buf); return s; } catch { return null; }
}
const MARKERS = /[涓鍧鐜銆锛寮绉鏄鍦鎴鍚鍏鍒鑻绋缁缂缃鍓鏃鏂鏉鏋鏌鐨鐩鐭鐮鍐鍑鍖鍔鍕鍙鍛鍝鍞鍟鍠鍩鍭鍮鍯鍰鍱鍲鍳鍴鍵鍶鍷鍸鍹鍺鍻鍼鍽鍾鍿]/;
function fixMojibake(s, map) {
  if (!s || !MARKERS.test(s)) return s;
  const bytes = gbkEncode(s, map);
  if (!bytes) return s;
  const fixed = validUtf8(bytes);
  if (!fixed) return s;
  if (/[\u0000-\u0008\u000e-\u001f]/.test(fixed)) return s;
  if (!/[\u4e00-\u9fff]/.test(fixed) && !/[A-Za-z0-9]/.test(fixed)) return s;
  return fixed;
}

const map = buildGbkEnc();
console.log("gbk encoder chars:", map.size);
const tests = ["涓у案绂佸尯 6.0.0", "鐜╁ 2", "鍧堅csshx@tom.com", "寮€濮�", "玩家 2", "丧尸禁区", "正常中文文本", "hello world"];
for (const s of tests) console.log(JSON.stringify(s), "->", JSON.stringify(fixMojibake(s, map)));

// apply to the zombie wts
const buf = fs.readFileSync("D:\\1\\wuxia-demo\\w3x-out\\test-zombie\\files\\war3map.wts");
const txt = new TextDecoder("utf-8").decode(buf);
const strs = [...txt.matchAll(/^STRING (\d+)\r?\n\{\r?\n([\s\S]*?)\r?\n\}/gm)];
let fixedCount = 0;
const sample = [];
for (const m of strs) {
  const fixed = fixMojibake(m[2], map);
  if (fixed !== m[2]) { fixedCount++; if (sample.length < 10) sample.push(m[1] + ": " + JSON.stringify(m[2].slice(0, 20)) + " -> " + JSON.stringify(fixed.slice(0, 30))); }
}
console.log("\nwts strings:", strs.length, "| fixed:", fixedCount);
console.log(sample.join("\n"));
