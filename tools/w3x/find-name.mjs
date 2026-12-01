
import fs from "node:fs";
const idx = JSON.parse(fs.readFileSync("D:\\1\\wuxia-demo\\tools\\w3x\\map-index.json", "utf8"));
console.log("total maps:", idx.length);
const named = idx.filter(r => r.name);
console.log("named:", named.length);
const re = /汪|狗|星人|奇妙|旅途|重生/;
const hits = idx.filter(r => r.name && re.test(r.name));
console.log("keyword hits:", hits.length);
for (const h of hits) console.log("  ", h.name, "|", h.size, "|", h.file.split("\\").pop());
// also show newest 10 with names
const withTime = idx.map(r => { let m = 0; try { m = fs.statSync(r.file).mtime.getTime(); } catch {} return { ...r, t: m }; }).sort((a, b) => b.t - a.t).slice(0, 10);
console.log("newest 10:");
for (const r of withTime) console.log("  " + new Date(r.t).toISOString().slice(0, 16), "|", r.name || "<none>", "|", r.file.split("\\").pop());
