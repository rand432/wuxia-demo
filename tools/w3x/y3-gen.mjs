
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
const work = "D:\\1\\wuxia-demo\\w3x-out\\y3-212630";
const outDir = "D:\\1\\wuxia-demo\\docs\\重生汪星人的奇妙旅途";
fs.mkdirSync(outDir, { recursive: true });
const q = (v) => { const s = String(v ?? ""); return /[",\n\r]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s; };
const csv = (rows) => "\uFEFF" + rows.map(r => r.map(q).join(",")).join("\r\n");
const load = (name) => JSON.parse(fs.readFileSync(path.join(work, "json", name + ".json"), "utf8"));
const attrRaw = zlib.inflateSync(fs.readFileSync(path.join(root, "attr_data"))).toString("utf8");
const attr = JSON.parse(attrRaw.slice(attrRaw.indexOf("{")));

// 1. attr csv
const rows = [["分组", "键", "描述", "默认值", "最小值", "最大值", "类型"]];
for (const group of ["b", "c", "p"]) {
  for (const item of attr[group] || []) {
    const [key, v] = item.items || [];
    const grow = v.m ? "→ " + v.m.map(x => x[0] + "×" + x[1]).join(" / ") : "";
    rows.push([group === "b" ? "基础属性" : group === "c" ? "自定义属性" : "主属性转换", key, (v.desc || v.d || "") + grow, v.default ?? "", v.minimun ?? "", v.maximun ?? "", v.type || ""]);
  }
}
fs.writeFileSync(path.join(outDir, "数值层_属性表.csv"), csv(rows), "utf8");
console.log("attr rows:", rows.length - 1);

// 2. rules csv
const rd = load("rule_data");
const rules = rd.rule || {};
const rrows = [["规则ID", "类型", "值"]];
for (const [k, v] of Object.entries(rules)) {
  const kind = typeof v === "string" && v.startsWith("lambda") ? "公式" : typeof v === "number" ? "数值" : typeof v === "boolean" ? "开关" : typeof v === "string" ? "文本" : Array.isArray(v) ? "数组" : "对象";
  rrows.push([k, kind, typeof v === "string" ? v : JSON.stringify(v)]);
}
fs.writeFileSync(path.join(outDir, "数值层_规则表.csv"), csv(rrows), "utf8");
console.log("rule rows:", rrows.length - 1);

// 3. damage matrix md
const dd = load("damage_data");
const arm = dd.arm || {}, atk = dd.atk || {};
const dmgMd = [];
dmgMd.push("# 数值层 · 攻防与商店");
dmgMd.push("");
dmgMd.push("## 1 · 攻击 / 防御类型");
dmgMd.push("");
dmgMd.push("| 攻击类型 | id | 防御类型 | id |");
dmgMd.push("|---|---|---|---|");
const atkList = Object.values(atk), armList = Object.values(arm);
for (let i = 0; i < Math.max(atkList.length, armList.length); i++) {
  dmgMd.push("| " + (atkList[i] ? atkList[i].n + " (" + atkList[i].i + ")" : "") + " | " + (atkList[i] ? atkList[i].i : "") + " | " + (armList[i] ? armList[i].n + " (" + armList[i].i + ")" : "") + " | " + (armList[i] ? armList[i].i : "") + " |");
}
dmgMd.push("");
dmgMd.push("## 2 · 伤害倍率矩阵");
dmgMd.push("");
dmgMd.push("| 攻击 \\ 防御 | " + armList.map(a => a.n).join(" | ") + " |");
dmgMd.push("|---|" + armList.map(() => "---:").join("|") + "|");
for (const a of atkList) {
  dmgMd.push("| " + a.n + " | " + armList.map(d => { const v = dd.dt[a.i + "_" + d.i]; return v === undefined ? "-" : v.toFixed(2); }).join(" | ") + " |");
}
dmgMd.push("");
dmgMd.push("倍率 >1 为克制，<1 为被克。当前只有两攻两防（倍率 0.8 / 1.2），说明本图不走复杂克制，主要靠属性堆叠。");
dmgMd.push("");
dmgMd.push("## 3 · 商店 / 平台道具（store_all，" + Object.keys(load("store_all")).length + " 件）");
dmgMd.push("");
dmgMd.push("| id | 名称 | 描述 |");
dmgMd.push("|---|---|---|");
for (const [id, it] of Object.entries(load("store_all"))) dmgMd.push("| " + id + " | " + (it.name || "") + " | " + (it.description || "").replace(/\n/g, " ") + " |");
dmgMd.push("");
fs.writeFileSync(path.join(outDir, "数值层_攻防与商店.md"), dmgMd.join("\n"), "utf8");
console.log("dmg md lines:", dmgMd.length);

// 4. roles csv
const ci = load("camp_info");
const roles = ci.roles || [];
const croles = [["角色ID", "名称", "阵营"]];
const roleCamps = [];
for (const c of ci.camps || []) {
  const [, camp] = c.items || [];
  if (camp) for (const r of camp.role_ids || []) roleCamps[r] = camp.name;
}
for (const r of roles) {
  const v = Array.isArray(r.items) ? r.items[1] : r;
  croles.push([v && v.id, v && (v.name || v.role_name || ""), roleCamps[v && v.id] || ""]);
}
fs.writeFileSync(path.join(outDir, "全表_角色阵营.csv"), csv(croles), "utf8");
console.log("roles:", croles.length - 1);
