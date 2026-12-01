
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const outDir = "D:\\1\\wuxia-demo\\w3x-out\\y3-212630\\json";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
// 1. header
console.log("=== header ===");
console.log(fs.readFileSync(path.join(outDir, "header.json"), "utf8").slice(0, 700));
// 2. attr_data raw parse attempt
const raw = fs.readFileSync(path.join(root, "attr_data"));
const dec = zlib.inflateSync(raw);
const s = dec.toString("utf8");
const start = s.indexOf("{");
try { const o = JSON.parse(s.slice(start)); console.log("\n=== attr_data parsed OK, keys:", Object.keys(o)); } catch (e) { console.log("\nattr_data parse err:", e.message, "| head:", JSON.stringify(s.slice(start, start + 200))); }
// 3. damage_data
console.log("\n=== damage_data ===");
console.log(fs.readFileSync(path.join(outDir, "damage_data.json"), "utf8").slice(0, 900));
// 4. store_all
console.log("\n=== store_all ===");
const st = JSON.parse(fs.readFileSync(path.join(outDir, "store_all.json"), "utf8"));
console.log("count:", Object.keys(st).length, "| sample:", JSON.stringify(Object.entries(st).slice(0, 2), null, 1).slice(0, 700));
// 5. game_modes
console.log("\n=== game_modes ===");
console.log(fs.readFileSync(path.join(outDir, "game_modes.json"), "utf8").slice(0, 400));
// 6. rule_data sample
console.log("\n=== rule_data ===");
const rd = JSON.parse(fs.readFileSync(path.join(outDir, "rule_data.json"), "utf8"));
const rules = rd.rule || {};
const keys = Object.keys(rules);
console.log("rules:", keys.length);
for (const k of keys.slice(0, 12)) console.log("  rule " + k + ": " + String(rules[k]).slice(0, 150));
// 7. camp_info
console.log("\n=== camp_info ===");
const ci = JSON.parse(fs.readFileSync(path.join(outDir, "camp_info.json"), "utf8"));
console.log("camps:", Array.isArray(ci.camps) ? ci.camps.length : typeof ci.camps, "| roles:", Array.isArray(ci.roles) ? ci.roles.length : typeof ci.roles);
console.log(JSON.stringify(ci.camps).slice(0, 400));
