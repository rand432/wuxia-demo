const task = await taskSpace("reference sheet retry");
const page = task.page("p1");
const url = "https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1";
try { await page.goto(url, { timeout: 90000 }); } catch (e) { console.log("goto:", String(e).slice(0, 100)); }
await page.waitForTimeout(12000);
console.log("title:", await page.title());
try { await page.screenshot({ path: "D:/1/wuxia-demo/.tools/ego/retry-0.png" }); console.log("shot0 ok"); } catch (e) { console.log("shot0 err", String(e).slice(0, 120)); }
await task.finish({ keep: [] });
