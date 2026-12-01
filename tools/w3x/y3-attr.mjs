
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
const dec = zlib.inflateSync(fs.readFileSync(path.join(root, "attr_data"))).toString("utf8");
const attr = JSON.parse(dec.slice(dec.indexOf("{")));
for (const k of Object.keys(attr)) {
  const v = attr[k];
  console.log("== " + k + " == type=" + (Array.isArray(v) ? "array(" + v.length + ")" : typeof v));
  console.log(JSON.stringify(v).slice(0, 900));
  console.log();
}
