
import fs from "node:fs";
const rd = JSON.parse(fs.readFileSync("D:\\1\\wuxia-demo\\w3x-out\\y3-212630\\json\\rule_data.json", "utf8"));
const rules = rd.rule || {};
const kinds = { lambda: [], number: [], bool: [], string: [], object: [], nullv: [] };
for (const [k, v] of Object.entries(rules)) {
  if (typeof v === "string" && v.trim().startsWith("lambda")) kinds.lambda.push([k, v]);
  else if (typeof v === "number") kinds.number.push([k, v]);
  else if (typeof v === "boolean") kinds.bool.push([k, v]);
  else if (typeof v === "string") kinds.string.push([k, v]);
  else if (v === null) kinds.nullv.push([k, v]);
  else kinds.object.push([k, v]);
}
console.log("rule kinds:", Object.fromEntries(Object.entries(kinds).map(([k, v]) => [k, v.length])));
console.log("\n--- lambda rules (" + kinds.lambda.length + ") ---");
for (const [k, v] of kinds.lambda) console.log("  " + k + ": " + v.replace(/\s+/g, " ").slice(0, 180));
console.log("\n--- number rules (" + kinds.number.length + ") ---");
console.log(kinds.number.map(([k, v]) => k + "=" + v).join(" · ").slice(0, 1500));
console.log("\n--- string rules ---");
for (const [k, v] of kinds.string.slice(0, 20)) console.log("  " + k + ": " + JSON.stringify(String(v).slice(0, 120)));
console.log("\n--- object rules (" + kinds.object.length + ") ---");
for (const [k, v] of kinds.object.slice(0, 6)) console.log("  " + k + ": " + JSON.stringify(v).slice(0, 300));
