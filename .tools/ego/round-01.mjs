const task = await taskSpace("tencent sheet inspect");
const page = task.page("p1");
await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 60000 });
await page.waitForTimeout(6000);
console.log("title:", await page.title());
console.log("url:", await page.url());
const snap = await page.snapshot();
console.log(String(snap).slice(0, 2500));
await task.finish({ keep: true });
