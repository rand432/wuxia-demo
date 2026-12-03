const task = await taskSpace("reference sheet eval5");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(12000);
try {
  const out = await page.evaluate(() => {
    const wm = window.SpreadsheetApp.workbook.worksheetManager;
    const id = wm.activeSheetId;
    const sh = wm.getSheetBySheetId(id);
    const keys = Object.keys(sh || {}).slice(0, 40);
    const proto = sh ? Object.getOwnPropertyNames(Object.getPrototypeOf(sh)).slice(0, 60) : null;
    return { id, name: sh ? (sh.name || sh.sheetName) : null, keys, proto };
  });
  console.log(JSON.stringify(out).slice(0, 2000));
} catch (e) { console.log("eval err", String(e).slice(0, 200)); }
await task.finish({ keep: [] });
