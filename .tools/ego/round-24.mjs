const task = await taskSpace("reference egg tabs 2");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=nedzfh&nlc=1", { timeout: 90000, waitUntil: "load" }); } catch (e) { console.log("goto", String(e).slice(0,80)); }
try { await page.waitForLoadState("networkidle", { timeout: 45000 }); } catch (e) { console.log("idle", String(e).slice(0,60)); }
await page.waitForTimeout(8000);
try {
  await page.screenshot({ path: "D:/1/wuxia-demo/.tools/ego/tab-divine3.png" });
  console.log("shot ok");
} catch (e) { console.log("shot err", String(e).slice(0, 120)); }
await task.finish({ keep: [] });
