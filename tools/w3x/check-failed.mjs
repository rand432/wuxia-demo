
import fs from "node:fs";
const idx = JSON.parse(fs.readFileSync("D:\\1\\wuxia-demo\\tools\\w3x\\map-index.json", "utf8"));
const failed = idx.filter(r => r.w3i == null);
console.log("no-w3i maps:", failed.length);
for (const r of failed) {
  let mt = "";
  try { mt = fs.statSync(r.file).mtime.toISOString().slice(0, 16); } catch {}
  console.log("  " + mt, "|", String(r.size).padStart(10), "|", r.file.split("\\").pop());
}
// also: any map with a wts containing 汪?
const hits = [];
for (const r of idx) if (r.name && /汪|奇妙|旅途|狗/.test(r.name)) hits.push(r.name);
console.log("name keyword hits:", hits.join(" | ") || "none");
