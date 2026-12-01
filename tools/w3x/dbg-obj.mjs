
import fs from "node:fs";
import path from "node:path";
const dir = "D:\\1\\wuxia-demo\\w3x-out\\test-zombie\\files";
const files = fs.readdirSync(dir);
console.log("extracted files:", files.join(" | "));
for (const f of files.filter(x => /w3[uathbdq]$/i.test(x))) {
  const buf = fs.readFileSync(path.join(dir, f));
  console.log("\n==" + f + "== size", buf.length, "head:", buf.subarray(0, 48).toString("hex"));
  console.log("  as latin1:", buf.subarray(0, 48).toString("latin1").replace(/[^\x20-\x7e]/g, "."));
  console.log("  version?", buf.readInt32LE(0), "count?", buf.readInt32LE(4));
}
