const fsp = await import("node:fs/promises");
const task = await taskSpace("reference sheet dump");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(12000);
for (const id of ["wqn2kx", "nedzfh", "xucb9d"]) {
  try {
    const out = await page.evaluate((sheetId) => {
      const wm = window.SpreadsheetApp.workbook.worksheetManager;
      const sh = wm.getSheetBySheetId(sheetId);
      if (!sh) return { id: sheetId, err: "no sheet" };
      const rows = [];
      for (let r = 0; r < 120; r++) {
        const row = [];
        for (let c = 0; c < 20; c++) {
          let cell = null;
          try { cell = sh.getCellDataAtPosition(r, c); } catch (e) {}
          const v = cell ? (cell.formattedValue != null ? cell.formattedValue : cell.value) : "";
          row.push(v == null ? "" : String(v));
        }
        if (row.some((x) => x !== "")) rows.push(row);
      }
      return { id: sheetId, rows };
    }, id);
    await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/dump-" + id + ".json", JSON.stringify(out));
    console.log(id, "rows:", (out.rows || []).length);
  } catch (e) { console.log(id, "err", String(e).slice(0, 120)); }
}
await task.finish({ keep: [] });
