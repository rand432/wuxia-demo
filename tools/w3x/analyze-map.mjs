
import fs from "node:fs";
import path from "node:path";
import { MPQ, parseW3i, parseWts, resolveTrigStrings, decodeText } from "./mpq.mjs";

// ---------- helpers ----------
const clean = (s) => (s || "").replace(/\|c[0-9a-fA-F]{8}/g, "").replace(/\|r/g, "").replace(/\|c[0-9a-fA-F]{2}/g, "").trim();
const cjk = (s) => /[\u4e00-\u9fff]/.test(s || "");
const q = (v) => { const s = String(v ?? ""); return /[",\n\r]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s; };
const csv = (rows) => "\uFEFF" + rows.map(r => r.map(q).join(",")).join("\r\n");

function parseIni(text) {
  const out = {};
  let cur = null;
  for (const line of text.split(/\r?\n/)) {
    const mm = line.match(/^\s*\[([^\]]+)\]\s*$/);
    if (mm) { cur = mm[1]; out[cur] = out[cur] || {}; continue; }
    if (!cur) continue;
    const eq = line.indexOf("=");
    if (eq < 0) continue;
    out[cur][line.slice(0, eq).trim()] = line.slice(eq + 1);
  }
  return out;
}

export function parseSlk(text) {
  const grid = new Map();
  let i = 0; const n = text.length;
  let curCol = 1, curRow = 1;
  while (i < n) {
    while (i < n && /\s/.test(text[i])) i++;
    if (i >= n) break;
    const start = i;
    let j = i + 1;
    while (j < n) {
      if (text[j] === '"') { j++; while (j < n && text[j] !== '"') { if (text[j] === "\\") j++; j++; } j++; continue; }
      if (text[j] === "\n" || text[j] === "\r") break;
      j++;
    }
    const rec = text.slice(start, j);
    i = j;
    const tokens = rec.split(";");
    if (tokens[0] !== "C") continue;
    let val = "";
    for (let k = 1; k < tokens.length; k++) {
      const tk = tokens[k];
      if (tk.startsWith("X")) curCol = parseInt(tk.slice(1), 10);
      else if (tk.startsWith("Y")) curRow = parseInt(tk.slice(1), 10);
      else if (tk.startsWith("K")) { let v = tk.slice(1); if (v.startsWith('"')) v = v.slice(1); if (v.endsWith('"')) v = v.slice(0, -1); val = v; }
    }
    if (!grid.has(curRow)) grid.set(curRow, new Map());
    grid.get(curRow).set(curCol, val);
  }
  return grid;
}

export function slkTable(text) {
  const grid = parseSlk(text);
  const headerRow = grid.get(1);
  if (!headerRow) return null;
  let maxCol = 1;
  for (const cells of grid.values()) for (const c of cells.keys()) if (c > maxCol) maxCol = c;
  const header = [];
  for (let c = 1; c <= maxCol; c++) header.push(headerRow.get(c) || ("c" + c));
  const rows = [];
  for (const [r, cells] of [...grid.entries()].sort((a, b) => a[0] - b[0])) {
    if (r === 1) continue;
    const obj = { _id: cells.get(1) || "" };
    for (let c = 2; c <= maxCol; c++) obj[header[c - 1]] = cells.get(c) ?? "";
    if (obj._id) rows.push(obj);
  }
  return { header, rows };
}

const STD = [
  "war3map.w3i", "war3map.wts", "war3map.j", "war3map.lua", "scripts\\war3map.j", "scripts\\war3map.lua",
  "war3map.w3u", "war3map.w3t", "war3map.w3a", "war3map.w3h", "war3map.w3b", "war3map.w3d", "war3map.w3q",
  "war3map.wtg", "war3map.wct", "war3map.w3r", "war3map.w3s", "war3map.w3c", "war3map.imp",
  "war3mapMisc.txt", "war3mapSkin.txt", "(listfile)",
];

export function analyzeMap(mapPath, outDir, opts = {}) {
  fs.mkdirSync(path.join(outDir, "files"), { recursive: true });
  fs.mkdirSync(path.join(outDir, "blocks"), { recursive: true });
  const m = new MPQ(mapPath);
  const mapName = path.basename(mapPath);
  const report = { map: mapName, size: m.size, base: m.base, blocks: m.blockTableSize, hash: m.hashTableSize, files: [], tables: {}, jass: null, notes: [] };

  // w3i / wts
  const w3iBuf = m.readFile("war3map.w3i");
  const info = parseW3i(w3iBuf);
  const wtsBuf = m.readFile("war3map.wts");
  const wts = wtsBuf ? parseWts(wtsBuf) : new Map();
  report.info = info ? {
    name: resolveTrigStrings(info.name || "", wts),
    author: resolveTrigStrings(info.author || "", wts),
    desc: resolveTrigStrings(info.description || "", wts),
    players: resolveTrigStrings(info.players || "", wts),
    version: info.version, saveCount: info.saveCount, editorVersion: info.editorVersion,
  } : null;

  // std files
  for (const name of STD) {
    let buf = null;
    try { buf = m.readFile(name); } catch { buf = null; }
    if (!buf) continue;
    const safe = name.replace(/[\\/]/g, "__");
    fs.writeFileSync(path.join(outDir, "files", safe), buf);
    report.files.push({ name, bytes: buf.length });
  }

  // block scan
  const stdSet = new Set(STD.map(s => s.toUpperCase()));
  const blocks = [];
  for (let i = 0; i < m.blockTableSize; i++) {
    const be = m.blockTable[i];
    if ((be.flags & 0x80000000) === 0 || be.fSize < 400 || be.fSize > (opts.maxBlock || 4 * 1024 * 1024)) continue;
    let buf = null;
    try { const r = m.readBlock(i, null); buf = r ? r[0] : null; } catch { buf = null; }
    if (!buf || buf.length < 400) continue;
    const head = buf.subarray(0, 96).toString("latin1");
    let kind = "bin";
    if (/^(\uFEFF)?ID;/.test(head) || /^\s*\[[^\]]+\]\s*[\r\n]/.test(head) || /^\[[A-Za-z]/.test(head)) kind = /^(\uFEFF)?ID;/.test(head) ? "slk" : "ini";
    else if (/function\s|globals/.test(buf.subarray(0, 400).toString("latin1"))) kind = "jass";
    else if (/^[ -~\r\n\t]{40,}$/.test(head)) kind = "text";
    if (kind === "bin") continue;
    fs.writeFileSync(path.join(outDir, "blocks", "b" + i + "." + kind + ".txt"), buf);
    blocks.push({ idx: i, size: buf.length, kind, text: buf.toString("utf8") });
  }
  m.close();

  // classify tables
  const t = { ini: {}, slk: {}, other: [] };
  for (const b of blocks) {
    if (b.kind === "ini") {
      const ini = parseIni(b.text);
      const ids = Object.keys(ini);
      if (!ids.length) continue;
      const sample = ini[ids[0]] || {};
      const keys = Object.keys(sample).map(k => k.toLowerCase());
      if (keys.includes("ubertip") || (keys.includes("name") && keys.includes("tip"))) {
        if (/^A/i.test(ids[0]) && keys.includes("ubertip")) t.ini.ability = { ...ini, _src: b.idx };
        else if (/^I/i.test(ids[0])) t.ini.item = { ...ini, _src: b.idx };
        else if (/^R/i.test(ids[0])) t.ini.upgrade = { ...ini, _src: b.idx };
        else if (/^E/i.test(ids[0])) t.ini.effect = { ...ini, _src: b.idx };
      } else if (keys.includes("bufftip") || keys.includes("buffubertip")) t.ini.buff = { ...ini, _src: b.idx };
      else t.other.push({ idx: b.idx, size: b.size, kind: "ini", ids: ids.length, sample: ids.slice(0, 3).join(",") });
    } else if (b.kind === "slk") {
      const tbl = slkTable(b.text);
      if (!tbl || !tbl.header.length) { t.other.push({ idx: b.idx, size: b.size, kind: "slk-unparsed" }); continue; }
      const h0 = String(tbl.header[0] || "") + "|" + String(tbl.header[1] || "");
      const rows = tbl.rows.length;
      if (/unitBalanceID/i.test(h0)) t.slk.unitBalance = tbl;
      else if (/unitID\|buffRadius/i.test(h0) || /^unitID\|/i.test(h0)) t.slk.unitData = tbl;
      else if (/unitWeapID/i.test(h0)) t.slk.unitWeapons = tbl;
      else if (/unitUIID/i.test(h0)) t.slk.unitUI = tbl;
      else if (/itemID/i.test(h0)) t.slk.item = tbl;
      else if (/upgradeid/i.test(h0)) t.slk.upgrade = tbl;
      else if (/alias\|code/i.test(h0)) t.slk.ability = tbl;
      else if (/DestructableID/i.test(h0)) t.slk.destructable = tbl;
      else if (/unitAbilID/i.test(h0)) t.slk.unitAbil = tbl;
      else t.other.push({ idx: b.idx, size: b.size, kind: "slk", rows, h: tbl.header.slice(1, 4).join(",") });
    }
  }
  report.tables = {
    ini: Object.fromEntries(Object.entries(t.ini).map(([k, v]) => [k, Object.keys(v).filter(x => x !== "_src").length])),
    slk: Object.fromEntries(Object.entries(t.slk).map(([k, v]) => [k, v.rows.length])),
    other: t.other,
  };


  // ---- binary object data (war3map.w3u/w3t/w3a/w3h/w3b/w3d/w3q) ----
  // 说明：不同工具的 w3u/w3t 版式不一致（有的每个修改项都重复带对象 id），
  // 这里用"字段指纹扫描"抽取 (对象id, 字段, 值)，对格式差异免疫。
  const isAscii4 = (s) => /^[A-Za-z0-9]{4}$/.test(s);
  const FIELD_NAMES = {
    unam: "单位名称", utip: "单位提示", utub: "单位说明",
    anam: "技能名称", atp1: "技能提示", aub1: "技能说明", ahot: "技能热键",
    bnam: "状态名称", btip: "状态提示", bub1: "状态说明",
    gnam: "科技名称", gtp1: "科技提示", gub1: "科技说明",
    inam: "物品名称", itip: "物品提示", itub: "物品说明", ides: "物品描述",
    dnam: "装饰名称", enam: "效果名称", Name: "名称",
  };
  const KNOWN_FIELDS = Object.keys(FIELD_NAMES);
  function scanObjectFile(buf, wtsMap) {
    const recs = [];
    const ids = new Set();
    for (let i = 4; i + 12 <= buf.length; i++) {
      if (i - 4 < 0) continue;
      const fid = buf.subarray(i, i + 4).toString("latin1");
      if (!KNOWN_FIELDS.includes(fid)) continue;
      const objId = buf.subarray(i - 4, i).toString("latin1");
      if (!isAscii4(objId)) continue;
      const type = buf.readInt32LE(i + 4);
      let p = i + 8, val = null;
      if (type === 3) {
        const s = p;
        while (p < buf.length && buf[p] !== 0) p++;
        val = buf.subarray(s, p).toString("utf8");
        if (p >= buf.length) continue;
      } else if (type === 0 || type === 4 || type === 5) val = buf.readInt32LE(p);
      else if (type === 1 || type === 2) val = buf.readFloatLE(p);
      else continue;
      if (typeof val !== "string") continue;
      val = val.replace(/TRIGSTR_(\d+)/g, (all, n2) => { const v = wtsMap && wtsMap.get(String(parseInt(n2, 10))); return v != null ? v : all; });
      if (!val) continue;
      ids.add(objId);
      recs.push({ objId, field: fid, fieldName: FIELD_NAMES[fid], value: val });
    }
    return { recs, ids: [...ids] };
  }
  const OBJ_FILES = { "war3map.w3u": "单位", "war3map.w3t": "物品", "war3map.w3a": "技能", "war3map.w3h": "状态/光环", "war3map.w3b": "破坏物", "war3map.w3d": "装饰物", "war3map.w3q": "科技" };
  const objects = {};
  for (const fname of Object.keys(OBJ_FILES)) {
    const fpath = path.join(outDir, "files", fname.replace(/[\\/]/g, "__"));
    if (!fs.existsSync(fpath)) continue;
    try { objects[fname] = scanObjectFile(fs.readFileSync(fpath), wts); }
    catch (e) { objects[fname] = { error: e.message, recs: [], ids: [] }; }
  }
  const objRows = [];
  for (const [fname, r] of Object.entries(objects)) {
    const byObj = new Map();
    for (const rec of r.recs) {
      if (!byObj.has(rec.objId)) byObj.set(rec.objId, {});
      const m2 = byObj.get(rec.objId);
      if (!m2[rec.field]) m2[rec.field] = rec.value;
    }
    for (const [id, m2] of byObj) {
      const nm = clean(m2.unam || m2.anam || m2.bnam || m2.gnam || m2.inam || m2.dnam || m2.Name || "");
      const tip = clean(m2.utip || m2.atp1 || m2.btip || m2.gtp1 || m2.itip || "");
      const uber = clean(m2.utub || m2.aub1 || m2.bub1 || m2.gub1 || m2.itub || m2.ides || "");
      if (!nm && !tip && !uber) continue;
      objRows.push({ file: fname, type: OBJ_FILES[fname], id, name: nm, tip, uber });
    }
  }
  report.tables.objects = Object.fromEntries(Object.entries(objects).map(([k, v]) => [k, v.recs ? v.ids.length : -1]));
  if (objRows.length) {
    const rows = [["类别", "对象ID", "名称", "提示", "说明"]];
    for (const r of objRows) rows.push([r.type, r.id, r.name, r.tip, r.uber.replace(/\n/g, " / ")]);
    fs.writeFileSync(path.join(outDir, "全表_对象数据.csv"), csv(rows), "utf8");
  }

  // ---- jass analysis ----
  let jassText = null, jassName = null;
  const jassFile = report.files.find(f => /war3map\.(j|lua)$/i.test(f.name));
  if (jassFile) {
    const buf = fs.readFileSync(path.join(outDir, "files", jassFile.name.replace(/[\\/]/g, "__")));
    jassText = decodeText(buf);
    jassName = jassFile.name;
  }
  if (!jassText) {
    const jb = blocks.find(b => b.kind === "jass");
    if (jb) { jassText = jb.text; jassName = "block#" + jb.idx; }
  }
  const J = { file: jassName, lines: 0, functions: 0, triggers: [], strings: [], timers: [], timeThresholds: [], pools: null, difficulty: null, keywords: {} };
  if (jassText) {
    const lines = jassText.split("\n");
    J.lines = lines.length;
    J.functions = (jassText.match(/^function\s+\w+\s+takes/gm) || []).length;
    const trig = [...jassText.matchAll(/\/\/\s*Trigger:\s*(.+)/g)].map(x => x[1].trim());
    J.triggers = [...new Set(trig)];
    const strs = [...jassText.matchAll(/"((?:[^"\\]|\\.)*)"/g)].map(x => x[1]).filter(cjk);
    J.strings = [...new Set(strs)];
    const timers = [];
    lines.forEach((l, i) => {
      const mm = l.match(/TimerStart\([^,]+,\s*([\d.]+),\s*(true|false)/);
      if (mm) timers.push({ interval: parseFloat(mm[1]), periodic: mm[2] === "true", line: i });
    });
    J.timers = timers;
    const th = [];
    lines.forEach(l => { const mm = l.match(/udg_Time\s*(<|<=|>|>=|==|!=)\s*(-?[\d.]+)/); if (mm) th.push({ op: mm[1], t: parseFloat(mm[2]) }); });
    J.timeThresholds = [...new Map(th.map(x => [x.t, x])).values()].sort((a, b) => a.t - b.t);
    const saves = [...jassText.matchAll(/YDWESaveStringByString\(\s*"([^"]*)"\s*,\s*"([^"]*)"\s*,\s*"([^"]*)"\s*\)/g)];
    if (saves.length) {
      const pools = {};
      for (const mm of saves) (pools[mm[1]] = pools[mm[1]] || []).push({ idx: mm[2], text: mm[3] });
      J.pools = pools;
    }
    const diffs = [...jassText.matchAll(/SaveReal\(YDHT,\s*\d+,\s*(0x[0-9A-Fa-f]+),\s*(-?[\d.]+)\)/g)];
    if (diffs.length > 5) {
      const byKey = {};
      for (const mm of diffs) (byKey[mm[1]] = byKey[mm[1]] || []).push(parseFloat(mm[2]));
      const keys = Object.keys(byKey);
      const len = Math.min(...keys.map(k => byKey[k].length));
      if (keys.length >= 2 && len >= 3) {
        const tiers = [];
        for (let i = 0; i < len; i++) { const row = {}; for (const k of keys) row[k] = byKey[k][i]; tiers.push(row); }
        J.difficulty = { keys, tiers };
      }
    }
    for (const kw of ["神赋", "词条", "吞噬", "宝库", "存档", "试炼", "难度", "符文", "宠物", "黑市", "钓鱼", "彩蛋", "天赋", "抽卡", "羁绊", "进化", "合成", "强化", "通关", "波"]) J.keywords[kw] = jassText.split(kw).length - 1;
    fs.writeFileSync(path.join(outDir, "jass-strings.txt"), J.strings.join("\n"), "utf8");
    fs.writeFileSync(path.join(outDir, "war3map.decoded.j"), jassText, "utf8");
  }
  report.jass = { file: J.file, lines: J.lines, functions: J.functions, triggers: J.triggers.length, strings: J.strings.length, pools: J.pools ? Object.keys(J.pools).length : 0, difficultyTiers: J.difficulty ? J.difficulty.tiers.length : 0 };

  // ---- write CSVs ----
  const nameOf = (tbl, id) => {
    const src = tbl === t.ini.ability ? t.ini.ability : tbl === t.ini.item ? t.ini.item : tbl === t.ini.upgrade ? t.ini.upgrade : tbl === t.ini.buff ? t.ini.buff : null;
    const rec = src && src[id];
    return rec ? clean(rec.Name || rec.name || "") : "";
  };
  if (t.slk.ability) {
    const rows = [["ID", "名称", "分类", "基础代码", "等级数", "冷却1-4", "耗蓝1-4", "射程1-4", "范围1-4", "持续1-4", "DataA", "DataB", "DataC", "DataD"]];
    for (const r of t.slk.ability.rows) {
      const nm = nameOf(t.ini.ability, r._id);
      const cat = (nm.match(/^【([^】]{1,12})】/) || [])[1] || "";
      rows.push([r._id, nm, cat, r.code || "", r.levels || "",
        ["Cool1","Cool2","Cool3","Cool4"].map(k => r[k]).filter(Boolean).join("/"),
        ["Cost1","Cost2","Cost3","Cost4"].map(k => r[k]).filter(Boolean).join("/"),
        ["Rng1","Rng2","Rng3","Rng4"].map(k => r[k]).filter(Boolean).join("/"),
        ["Area1","Area2","Area3","Area4"].map(k => r[k]).filter(Boolean).join("/"),
        ["Dur1","Dur2","Dur3","Dur4"].map(k => r[k]).filter(Boolean).join("/"),
        ["DataA1","DataA2","DataA3","DataA4"].map(k => r[k]).filter(Boolean).join("/"),
        ["DataB1","DataB2","DataB3","DataB4"].map(k => r[k]).filter(Boolean).join("/"),
        ["DataC1","DataC2","DataC3","DataC4"].map(k => r[k]).filter(Boolean).join("/"),
        ["DataD1","DataD2","DataD3","DataD4"].map(k => r[k]).filter(Boolean).join("/")]);
    }
    fs.writeFileSync(path.join(outDir, "数值层_技能表.csv"), csv(rows), "utf8");
  }
  if (t.slk.item) {
    const rows = [["ID", "名称", "品质", "class", "Level", "金币", "木材", "HP", "armor", "abilList", "uses"]];
    for (const r of t.slk.item.rows) {
      const nm = nameOf(t.ini.item, r._id);
      const qual = (nm.match(/^【([^】]{1,4})】/) || [])[1] || "";
      rows.push([r._id, nm, qual, r.class || "", r.Level || "", r.goldcost || "", r.lumbercost || "", r.HP || "", r.armor || "", r.abilList || "", r.uses || ""]);
    }
    fs.writeFileSync(path.join(outDir, "数值层_物品表.csv"), csv(rows), "utf8");
  }
  if (t.slk.unitBalance) {
    const byId = new Map();
    for (const key of ["unitBalance", "unitData", "unitWeapons", "unitUI"]) {
      if (!t.slk[key]) continue;
      for (const r of t.slk[key].rows) byId.set(r._id, { ...(byId.get(r._id) || {}), ...r });
    }
    const rows = [["ID", "名称", "等级", "生命", "魔法", "护甲", "护甲类型", "移速", "力量", "敏捷", "智力", "成长", "攻击加成", "攻击间隔", "射程", "金币", "木材"]];
    for (const [id, u] of byId) rows.push([id, clean(u.name || ""), u.level || "", u.HP || "", u.mana0 || "", u.def || "", u.armor || "", u.spd || "", u.STR || "", u.AGI || "", u.INT || "", [u.STRplus, u.AGIplus, u.INTplus].join("/"), u.dmgplus1 || "", u.cool1 || "", u.rangeN1 || "", u.goldcost || "", u.lumbercost || ""]);
    fs.writeFileSync(path.join(outDir, "数值层_单位表.csv"), csv(rows), "utf8");
  }
  if (t.slk.upgrade) {
    const rows = [["ID", "名称", "class", "最高等级", "base1-4", "mod1-4", "effect1-4", "金币基数", "金币增量"]];
    for (const r of t.slk.upgrade.rows) rows.push([r._id, nameOf(t.ini.upgrade, r._id), r.class || "", r.maxlevel || "", [r.base1, r.base2, r.base3, r.base4].join("/"), [r.mod1, r.mod2, r.mod3, r.mod4].join("/"), [r.effect1, r.effect2, r.effect3, r.effect4].join("/"), r.goldbase || "", r.goldmod || ""]);
    fs.writeFileSync(path.join(outDir, "数值层_科技表.csv"), csv(rows), "utf8");
  }
  if (J.pools) {
    const rows = [["分组", "序号", "文本"]];
    for (const [k, arr] of Object.entries(J.pools)) for (const it of arr) rows.push([k, it.idx, it.text]);
    fs.writeFileSync(path.join(outDir, "词条池.csv"), csv(rows), "utf8");
  }

  // ---- text dump ----
  const dump = [];
  if (objRows.length) {
    dump.push("===== 对象数据（二进制 w3u/w3t/w3a）" + objRows.length + " =====");
    for (const r of objRows) {
      dump.push("◆ " + (r.name || "<无名称>") + "  (" + r.type + " " + r.id + ")");
      if (r.tip) dump.push("  提: " + r.tip);
      if (r.uber) dump.push("  效: " + r.uber.replace(/\n+/g, " / "));
    }
    dump.push("");
  }
  const sections = [
    ["技能/物品技能", t.ini.ability, (r) => " 提: " + clean(r.Tip || "") + "\n 效: " + clean(r.Ubertip || "").replace(/\|n/g, " / ")],
    ["物品", t.ini.item, (r) => " 属: " + clean(r.Description || "") + "\n 效: " + clean(r.Ubertip || "").replace(/\|n/g, " / ")],
    ["科技/升级", t.ini.upgrade, (r) => " 提: " + clean(r.Tip || "") + "\n 效: " + clean(r.Ubertip || "").replace(/\|n/g, " / ")],
    ["光环/状态", t.ini.buff, (r) => " 效: " + clean(r.Buffubertip || r.Tip || "").replace(/\|n/g, " / ")],
  ];
  for (const [title, src, fmt] of sections) {
    if (!src) continue;
    const ids = Object.keys(src).filter(x => x !== "_src");
    dump.push("===== " + title + " " + ids.length + " =====");
    for (const id of ids) { const r = src[id]; const nm = clean(r.Name || r.name || ""); if (!nm && !r.Tip) continue; dump.push("◆ " + (nm || "<无名称>") + "  (" + id + ")"); dump.push(fmt(r).trimEnd()); }
    dump.push("");
  }
  if (dump.length) fs.writeFileSync(path.join(outDir, "全表.txt"), dump.join("\n"), "utf8");

  // ---- docs ----
  const L = [];
  L.push("# " + (report.info && clean(report.info.name) || path.basename(mapPath)) + " · 解析报告");
  L.push("");
  L.push("> 文件：" + mapPath + "（" + (m.size / 1048576).toFixed(1) + " MB）");
  L.push("> 工具：tools/w3x（自研 MPQ 解析 + SLK/INI + JASS 反推）");
  L.push("");
  L.push("## 0 · 元信息");
  L.push("");
  L.push("| 项 | 值 |");
  L.push("|---|---|");
  if (report.info) {
    L.push("| 图名 | " + clean(report.info.name) + " |");
    L.push("| 作者 | " + clean(report.info.author) + " |");
    L.push("| 人数 | " + clean(report.info.players) + " |");
    L.push("| w3i 版本 / 保存次数 | " + report.info.version + " / " + report.info.saveCount + " |");
  } else L.push("| 图名 | <w3i 读取失败> |");
  L.push("| MPQ | base " + m.base + " · 块 " + m.blockTableSize + " · 哈希表 " + m.hashTableSize + " |");
  L.push("");
  L.push("## 1 · 数据规模");
  L.push("");
  L.push("| 表 | 条数 |");
  L.push("|---|---:|");
  for (const [k, v] of Object.entries(report.tables.ini)) L.push("| INI " + k + " | " + v + " |");
  for (const [k, v] of Object.entries(report.tables.slk)) L.push("| SLK " + k + " | " + v + " |");
  L.push("");
  if (J.file) {
    L.push("## 2 · 脚本");
    L.push("");
    L.push("| 项 | 值 |");
    L.push("|---|---|");
    L.push("| 文件 | " + J.file + " |");
    L.push("| 行数 | " + J.lines + " |");
    L.push("| 函数 | " + J.functions + " |");
    L.push("| 触发器（中文名） | " + J.triggers.length + " |");
    L.push("| 中文串（去重） | " + J.strings.length + " |");
    if (J.pools) L.push("| 文本池（YDWESaveStringByString） | " + Object.keys(J.pools).length + " 组 |");
    if (J.difficulty) L.push("| 难度档（SaveReal 三键序列） | " + J.difficulty.tiers.length + " 档 |");
    L.push("");
    if (J.triggers.length) { L.push("### 触发器一览（前 60）"); L.push(""); L.push(J.triggers.slice(0, 60).map(x => "- " + x).join("\n")); L.push(""); }
    if (J.difficulty) {
      L.push("### 难度系数（自动识别）");
      L.push("");
      L.push("| 档 | " + J.difficulty.keys.join(" | ") + " |");
      L.push("|---|" + J.difficulty.keys.map(() => "---:").join("|") + "|");
      J.difficulty.tiers.forEach((row, i) => L.push("| " + (i + 1) + " | " + J.difficulty.keys.map(k => row[k]).join(" | ") + " |"));
      L.push("");
    }
    if (J.timeThresholds.length) {
      L.push("### 时间阈值（udg_Time）");
      L.push("");
      L.push(J.timeThresholds.map(x => x.t + "s").join(" · "));
      L.push("");
    }
    const iv = {};
    for (const tm of J.timers) iv[tm.interval] = (iv[tm.interval] || 0) + 1;
    if (Object.keys(iv).length) {
      L.push("### 定时器间隔");
      L.push("");
      L.push(Object.entries(iv).sort((a, b) => Number(a[0]) - Number(b[0])).map(([k, v]) => k + "s×" + v).join(" · "));
      L.push("");
    }
    L.push("### 关键词命中");
    L.push("");
    L.push(Object.entries(J.keywords).filter(([, v]) => v).sort((a, b) => b[1] - a[1]).map(([k, v]) => k + " " + v).join(" · "));
    L.push("");
  }
  if (J.pools) {
    L.push("## 3 · 文本池");
    L.push("");
    L.push("| 组 | 条数 | 样例 |");
    L.push("|---|---:|---|");
    for (const [k, arr] of Object.entries(J.pools)) L.push("| " + k + " | " + arr.length + " | " + arr.slice(0, 3).map(x => x.text).join(" / ") + " |");
    L.push("");
  }
  L.push("## 4 · 产出文件");
  L.push("");
  L.push("| 文件 | 内容 |");
  L.push("|---|---|");
  for (const f of fs.readdirSync(outDir)) { const st = fs.statSync(path.join(outDir, f)); if (st.isFile()) L.push("| " + f + " | " + (st.size / 1024).toFixed(0) + " KB |"); }
  fs.writeFileSync(path.join(outDir, "解析报告.md"), L.join("\n"), "utf8");
  fs.writeFileSync(path.join(outDir, "meta.json"), JSON.stringify({ ...report, jassDetail: { triggers: J.triggers, keywords: J.keywords, timers: J.timers.length } }, null, 1), "utf8");

  return { outDir, info: report.info, tables: report.tables, jass: report.jass };
}

if (process.argv[1] && process.argv[1].endsWith("analyze-map.mjs")) {
  const [mapPath, outDirArg] = process.argv.slice(2);
  if (!mapPath) { console.error("usage: node analyze-map.mjs <map.w3x> [outDir]"); process.exit(2); }
  const base = path.basename(mapPath).replace(/\.(w3x|w3m)$/i, "");
  const outDir = outDirArg || path.join(process.cwd(), "w3x-out", base);
  const res = analyzeMap(mapPath, outDir);
  console.log(JSON.stringify({ outDir: res.outDir, name: res.info && res.info.name, tables: res.tables, jass: res.jass }, null, 1));
}