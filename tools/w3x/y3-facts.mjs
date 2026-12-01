
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
const work = "D:\\1\\wuxia-demo\\w3x-out\\y3-212630";
const load = (n) => JSON.parse(fs.readFileSync(path.join(work, "json", n + ".json"), "utf8"));
const attrRaw = zlib.inflateSync(fs.readFileSync(path.join(root, "attr_data"))).toString("utf8");
const attr = JSON.parse(attrRaw.slice(attrRaw.indexOf("{")));
console.log("基础属性 b:");
for (const it of attr.b) { const [k, v] = it.items; console.log("  " + k.padEnd(20) + "| " + v.desc + " | 默认 " + v.default + " | " + v.minimun + "~" + v.maximun); }
console.log("\n自定义属性 c (" + attr.c.length + "):");
console.log(attr.c.map(it => it.items[0] + "=" + it.items[1].desc).join(" | "));
console.log("\n主属性 p:");
for (const it of attr.p) { const [k, v] = it.items; console.log("  " + v.d + " (" + v.k + ") -> " + v.m.map(x => x[0] + "×" + x[1]).join(", ")); }
const ci = load("camp_info");
console.log("\nroles:", JSON.stringify(ci.roles).slice(0, 600));
const sc = load("game_shortcut_data");
console.log("\nshortcuts (" + Object.keys(sc).length + "):", Object.keys(sc).join(", "));
const jw = load("jump_word_data");
console.log("\njump words keys:", Object.keys(jw).join(", "));
console.log("jump sample:", JSON.stringify(Object.entries(jw)[0]).slice(0, 400));
