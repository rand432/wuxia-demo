const fsp = await import("node:fs/promises");
const task = await taskSpace("reference div dump");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(10000);
await page.click("text=第三赛季占卜", { timeout: 15000 });
await page.waitForTimeout(8000);
const out = await page.evaluate(() => {
  const wm = window.SpreadsheetApp.workbook.worksheetManager;
  const sh = wm.getSheetBySheetId(wm.activeSheetId);
  const rows = [];
  for (let r = 0; r < 100; r++) {
    const row = [];
    for (let c = 0; c < 18; c++) {
      let cell = null;
      try { cell = sh.getCellDataAtPosition(r, c); } catch (e) {}
      const v = cell ? (cell.formattedValue != null ? cell.formattedValue : cell.value) : "";
      row.push(v == null ? "" : String(v));
    }
    if (row.some((x) => x !== "")) rows.push(row.join(" | "));
  }
  return { id: wm.activeSheetId, rows };
});
await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/div-rows.json", JSON.stringify(out));
console.log("id:", out.id, "rows:", out.rows.length);
console.log(out.rows.slice(0, 20).join(String.fromCharCode(10)).slice(0, 2000));
await task.finish({ keep: [] });
