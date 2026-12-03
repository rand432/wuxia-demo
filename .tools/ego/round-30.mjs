const task = await taskSpace("reference sheet eval4");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(12000);
try {
  const out = await page.evaluate(() => {
    const wm = window.SpreadsheetApp.workbook.worksheetManager;
    const keys = Object.keys(wm).slice(0, 40);
    const proto = Object.getOwnPropertyNames(Object.getPrototypeOf(wm)).slice(0, 60);
    let active = null;
    try {
      if (typeof wm.getActiveWorksheet === "function") {
        const ws = wm.getActiveWorksheet();
        active = { keys: Object.keys(ws).slice(0, 20), proto: Object.getOwnPropertyNames(Object.getPrototypeOf(ws)).slice(0, 40) };
      }
    } catch (e) { active = "err"; }
    return { keys, proto, active };
  });
  console.log(JSON.stringify(out).slice(0, 2000));
} catch (e) { console.log("eval err", String(e).slice(0, 200)); }
await task.finish({ keep: [] });
