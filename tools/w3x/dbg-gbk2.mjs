
const dec = new TextDecoder("gbk");
const m = new Map();
for (let b1 = 0x81; b1 <= 0xfe; b1++) {
  for (let b2 = 0x40; b2 <= 0xff; b2++) {
    if (b2 === 0x7f) continue;
    const ch = dec.decode(Buffer.from([b1, b2]));
    if (ch.length === 1 && !m.has(ch)) m.set(ch, [b1, b2]);
  }
}
console.log("map size:", m.size);
const s = "鐜╁ 2";
for (const ch of s) {
  const v = m.get(ch);
  console.log(JSON.stringify(ch), "U+" + ch.codePointAt(0).toString(16), "->", v ? v.join(",") : "MISSING");
}
// manual attempt
const bytes = [];
for (const ch of s) { const v = m.get(ch); if (v) bytes.push(...v); }
console.log("bytes:", Buffer.from(bytes).toString("hex"));
try { console.log("utf8:", JSON.stringify(new TextDecoder("utf-8", { fatal: true }).decode(Buffer.from(bytes)))); } catch (e) { console.log("utf8 fail", e.message); }
