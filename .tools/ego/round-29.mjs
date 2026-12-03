const task = await taskSpace("reference sheet eval3");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(12000);
try {
  const out = await page.evaluate(() => {
    const wb = window.SpreadsheetApp.workbook;
    const keys = Object.keys(wb).slice(0, 50);
    let sheetsInfo = null;
    try {
      const s = wb.sheets;
      if (Array.isArray(s)) sheetsInfo = s.slice(0, 5).map((x) => ({ keys: Object.keys(x).slice(0, 15), name: x.name || x.sheetName || null }));
      else if (s) sheetsInfo = Object.keys(s).slice(0, 5);
    } catch (e) {}
    return { keys, sheetsInfo };
  });
  console.log(JSON.stringify(out).slice(0, 1500));
} catch (e) { console.log("eval err", String(e).slice(0, 200)); }
await task.finish({ keep: [] });
