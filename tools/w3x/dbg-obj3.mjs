
import fs from "node:fs";
const buf = fs.readFileSync("D:\\1\\wuxia-demo\\w3x-out\\test-zombie\\files\\war3map.w3a");
function tryParse(withEnd) {
  let p = 0;
  const i32 = () => { const v = buf.readInt32LE(p); p += 4; return v; };
  const id4 = () => { const s = buf.subarray(p, p + 4).toString("latin1"); p += 4; return s; };
  const cstr = () => { const s = p; while (p < buf.length && buf[p] !== 0) p++; const v = buf.subarray(s, p).toString("utf8"); p++; return v; };
  const out = [];
  try {
    const ver = i32();
    for (let table = 0; table < 2; table++) {
      const count = i32();
      if (count < 0 || count > 5000) throw new Error("bad count " + count);
      for (let k = 0; k < count; k++) {
        const oldId = id4(), newId = id4();
        const n = i32();
        if (n < 0 || n > 500) throw new Error("bad mods " + n);
        const mods = {};
        for (let j = 0; j < n; j++) {
          const mid = id4();
          const type = i32();
          let val;
          if (type === 3) val = cstr();
          else if (type === 0 || type === 4 || type === 5) val = i32();
          else if (type === 1 || type === 2) { val = buf.readFloatLE(p); p += 4; }
          else if (type >= 6 && type <= 9) { const c = i32(); for (let q2 = 0; q2 < c; q2++) i32(); val = "<list" + c + ">"; }
          else throw new Error("bad type " + type);
          if (withEnd) { const e = i32(); void e; }
          mods[mid] = val;
        }
        out.push({ oldId, newId, mods });
      }
    }
  } catch (e) { return { ok: false, err: e.message, p, ver: null, n: out.length }; }
  return { ok: true, p, len: buf.length, n: out.length, sample: out.slice(0, 3) };
}
console.log("withEnd:", JSON.stringify(tryParse(true)).slice(0, 500));
console.log("noEnd:", JSON.stringify(tryParse(false)).slice(0, 800));
