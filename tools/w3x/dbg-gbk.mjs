
const dec = new TextDecoder("gbk");
const s = "鐜╁ 2";
console.log("chars:", [...s].map(c => c + "=U+" + c.codePointAt(0).toString(16)).join(" "));
// brute force: find pair that decodes to the box char
const target = [...s][1];
console.log("target:", target, "U+" + target.codePointAt(0).toString(16));
let found = null;
for (let b1 = 0x81; b1 <= 0xfe && !found; b1++) {
  for (let b2 = 0x40; b2 <= 0xff; b2++) {
    if (b2 === 0x7f) continue;
    const r = dec.decode(Buffer.from([b1, b2]));
    if (r === target) { found = [b1, b2]; break; }
  }
}
console.log("pair:", found);
// check bulk map entry
const chunks = [];
for (let b1 = 0x81; b1 <= 0xfe; b1++) for (let b2 = 0x40; b2 <= 0xfe; b2++) { if (b2 === 0x7f) continue; chunks.push(b1, b2, 0x0a); }
const txt = dec.decode(Buffer.from(chunks));
const chars = txt.split("\n");
console.log("bulk chars:", chars.length, "| contains target?", chars.includes(target));
const idx = chars.indexOf(target);
console.log("idx:", idx);
