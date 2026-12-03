const task = await taskSpace("reference sheet eval6");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(12000);
try {
  const out = await page.evaluate(() => {
    const wm = window.SpreadsheetApp.workbook.worksheetManager;
    const sh = wm.getSheetBySheetId("stg0yc");
    const c = sh.getCellDataAtPosition(0, 0);
    let info = null;
    if (c) info = { type: typeof c, keys: Object.keys(c).slice(0, 25) };
    return { cell: info, rowCount: sh.getRowCount ? sh.getRowCount() : null, colCount: sh.getColCount ? sh.getColCount() : null };
  });
  console.log(JSON.stringify(out).slice(0, 1200));
} catch (e) { console.log("eval err", String(e).slice(0, 250)); }
await task.finish({ keep: [] });
