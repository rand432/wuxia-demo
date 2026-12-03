const task = await taskSpace("reference cell shape");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(9000);
await page.click("text=第三赛季占卜", { timeout: 15000 });
await page.waitForTimeout(7000);
const out = await page.evaluate(() => {
  const wm = window.SpreadsheetApp.workbook.worksheetManager;
  const sh = wm.getSheetBySheetId(wm.activeSheetId);
  const samples = [];
  for (let r = 0; r < 6; r++) {
    const row = [];
    for (let c = 0; c < 4; c++) {
      let cell = null;
      try { cell = sh.getCellDataAtPosition(r, c); } catch (e) {}
      if (!cell) { row.push(null); continue; }
      row.push({ v: cell.value, f: cell.formattedValue });
    }
    samples.push(row);
  }
  return JSON.stringify(samples).slice(0, 1500);
});
console.log(out);
await task.finish({ keep: [] });
