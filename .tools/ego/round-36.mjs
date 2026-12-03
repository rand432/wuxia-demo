const fsp = await import("node:fs/promises");
const task = await taskSpace("reference tab click");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(10000);
try {
  await page.evaluate(() => {
    const links = Array.from(document.querySelectorAll("a"));
    const target = links.find((a) => (a.getAttribute("href") || "").includes("tab=nedzfh"));
    if (target) target.click();
  });
  console.log("clicked");
} catch (e) { console.log("click err", String(e).slice(0, 100)); }
await page.waitForTimeout(9000);
try {
  const out = await page.evaluate(() => {
    const wm = window.SpreadsheetApp.workbook.worksheetManager;
    const sh = wm.getSheetBySheetId("nedzfh");
    if (!sh) return { err: "no sheet", active: wm.activeSheetId };
    const rows = [];
    for (let r = 0; r < 80; r++) {
      const row = [];
      for (let c = 0; c < 16; c++) {
        let cell = null;
        try { cell = sh.getCellDataAtPosition(r, c); } catch (e) {}
        const v = cell ? (cell.formattedValue != null ? cell.formattedValue : cell.value) : "";
        row.push(v == null ? "" : String(v));
      }
      if (row.some((x) => x !== "")) rows.push(row.join(" | "));
    }
    return { active: wm.activeSheetId, rows };
  });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/dump-nedzfh.json", JSON.stringify(out));
  console.log("active:", out.active, "rows:", (out.rows || []).length);
  const joined = (out.rows || []).slice(0, 12).join(String.fromCharCode(10));
  console.log(joined.slice(0, 1200));
} catch (e) { console.log("read err", String(e).slice(0, 150)); }
await task.finish({ keep: [] });
