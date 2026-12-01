
import fs from "node:fs";
import path from "node:path";
const root = "D:\\kkduizhan\\Games\\y3\\2.0\\game\\LocalData\\etc\\maps\\MjEyNjMw_0";
const names = ["header","setting","attr_data","damage_data","dungeon_info","proj_trigger","global_script","trigger_var","archive_data","archive_table_data","global_archive_data","rule_data","game_modes","custom_event","jump_word_data","store_all","camp_info","match_info","trigger_level_enable","random_archive","steam_product","billboard_data","game_shortcut_data","font_data"];
for (const n of names) {
  const p = path.join(root, n);
  try {
    const st = fs.statSync(p);
    const buf = fs.readFileSync(p);
    const head = buf.subarray(0, 120);
    const hex = head.toString("hex").slice(0, 60);
    const utf8 = head.toString("utf8").replace(/[^\x20-\x7e\u4e00-\u9fff]/g, ".");
    console.log(n.padEnd(22) + "| " + String(st.size).padStart(7) + "B | " + hex + " | " + utf8);
  } catch (e) { console.log(n, "ERR", e.message); }
}
// custom dir top-level
console.log("\n== custom/ ==");
for (const e of fs.readdirSync(path.join(root, "custom"), { withFileTypes: true }).slice(0, 30)) {
  const p = path.join(root, "custom", e.name);
  const s = fs.statSync(p);
  console.log("  " + (e.isDirectory() ? "D" : "F") + " " + String(s.size).padStart(9) + "  " + e.name);
}
