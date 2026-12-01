
import fs from "node:fs";
const buf = fs.readFileSync("D:\\1\\wuxia-demo\\w3x-out\\test-zombie\\files\\war3map.w3u");
// group into 4-byte words, print first 40 words with ascii
const words = [];
for (let i = 0; i + 4 <= Math.min(buf.length, 240); i += 4) {
  const w = buf.readUInt32LE(i);
  const s = buf.subarray(i, i + 4).toString("latin1");
  words.push(i + ": " + Buffer.from(buf.subarray(i, i + 4)).toString("hex") + "  " + (s.replace(/[^\x20-\x7e]/g, ".")) + "  (" + w + ")");
}
console.log(words.join("\n"));
console.log("\n=== find 'unam' anchors ===");
let idx = -1; let shown = 0;
while ((idx = buf.indexOf("unam", idx + 1)) >= 0 && shown < 4) {
  console.log("--- at", idx, "---");
  console.log(buf.subarray(Math.max(0, idx - 24), idx + 60).toString("hex"));
  console.log(JSON.stringify(buf.subarray(Math.max(0, idx - 24), idx + 60).toString("latin1").replace(/[^\x20-\x7e\u4e00-\u9fff]/g, ".")));
  shown++;
}
