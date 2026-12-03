const task = await taskSpace("reference sheet eval2");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(12000);
try {
  const out = await page.evaluate(() => {
    const A = window.SpreadsheetApp;
    const T = window.tdocs;
    return {
      Akeys: A ? Object.keys(A).slice(0, 30) : null,
      Atype: typeof A,
      Tkeys: T ? Object.keys(T).slice(0, 30) : null,
      hasGetActive: A && typeof A.getActiveSpreadsheet === "function",
      clientVarsKeys: window.clientVars ? Object.keys(window.clientVars).slice(0, 20) : null,
    };
  });
  console.log(JSON.stringify(out));
} catch (e) { console.log("eval err", String(e).slice(0, 200)); }
await task.finish({ keep: [] });
