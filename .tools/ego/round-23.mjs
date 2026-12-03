const task = await taskSpace("reference egg tabs");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=nedzfh&nlc=1", { timeout: 90000 }); } catch (e) { console.log("goto", String(e).slice(0,100)); }
await page.waitForTimeout(15000);
try {
  const p = await page.screenshot({ path: "D:/1/wuxia-demo/.tools/ego/tab-divine2.png" });
  console.log("shot ok", JSON.stringify(p).slice(0, 120));
} catch (e) { console.log("shot err", String(e).slice(0, 200)); }
await task.finish({ keep: [] });
