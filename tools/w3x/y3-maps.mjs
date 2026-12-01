
import fs from "node:fs";
import path from "node:path";
const mapsRoot = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps";
const dirs = fs.readdirSync(mapsRoot);
console.log("cached map dirs:", dirs.join(" | "));
for (const d of dirs) {
  const b64 = d.replace(/_0$/, "");
  let id = "";
  try { id = Buffer.from(b64, "base64").toString("utf8"); } catch {}
  const full = path.join(mapsRoot, d);
  let subs = [];
  try { subs = fs.readdirSync(full); } catch {}
  let nameHit = "";
  let infoLen = 0;
  for (const s of subs) {
    const p = path.join(full, s);
    try {
      if (s === "custom") {
        const fi = path.join(p, "file_info.txt");
        if (fs.existsSync(fi)) {
          infoLen = fs.statSync(fi).size;
          const txt = fs.readFileSync(fi).toString("utf8");
          const mm = txt.match(/[\u4e00-\u9fff][^\r\n"',]{2,30}/g);
          if (mm) nameHit = [...new Set(mm)].slice(0, 6).join(" / ");
        }
      }
    } catch {}
  }
  const st = fs.statSync(full);
  console.log("\n" + d + " (id=" + id + ") mtime=" + st.mtime.toISOString().slice(0, 16) + " subs=" + subs.join(",") + " fileInfo=" + infoLen);
  if (nameHit) console.log("  names:", nameHit.slice(0, 300));
}
