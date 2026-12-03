const task = await taskSpace("reference tab switch");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(10000);
try {
  const info = await page.evaluate(() => {
    const wm = window.SpreadsheetApp.workbook.worksheetManager;
    const sh = wm.getSheetBySheetId("nedzfh");
    const proto = sh ? Object.getOwnPropertyNames(Object.getPrototypeOf(sh)).filter((k) => /act|select|show|open|switch/i.test(k)) : [];
    const wbProto = Object.getOwnPropertyNames(Object.getPrototypeOf(window.SpreadsheetApp.workbook)).filter((k) => /act|select|show|open|switch|sheet/i.test(k)).slice(0, 40);
    return { proto, wbProto, active: wm.activeSheetId };
  });
  console.log(JSON.stringify(info).slice(0, 800));
} catch (e) { console.log("info err", String(e).slice(0, 120)); }
try {
  await page.click("text=第三赛季占卜", { timeout: 15000 });
  await page.waitForTimeout(6000);
  const st = await page.evaluate(() => window.SpreadsheetApp.workbook.worksheetManager.activeSheetId);
  console.log("after click active:", st);
} catch (e) { console.log("click err", String(e).slice(0, 150)); }
await task.finish({ keep: [] });
