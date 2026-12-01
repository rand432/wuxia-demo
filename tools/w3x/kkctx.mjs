
import fs from "node:fs";
const f = "D:\\kkduizhan\\log\\2026_11_30 22_43_29.966\\platform.log";
const txt = new TextDecoder("gbk").decode(fs.readFileSync(f));
const lines = txt.split(/\r?\n/);
const idxs = [];
lines.forEach((l, i) => { if (/汪星人|奇妙旅途/.test(l)) idxs.push(i); });
console.log("hits at lines:", idxs.join(","));
for (const i of idxs.slice(0, 1)) {
  console.log("---- context ----");
  console.log(lines.slice(Math.max(0, i - 6), i + 40).join("\n").slice(0, 3000));
}
