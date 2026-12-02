const fsp = await import("node:fs/promises");
const task = await taskSpace("tencent sheet inspect");
const page = task.page("p1");
await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 60000 });
await page.waitForTimeout(8000);
const res = await page.cdp("Page.captureScreenshot", { format: "png" });
await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/sheet-danka.png", Buffer.from(res.data, "base64"));
console.log("saved bytes:", res.data.length, "title:", await page.title());
await task.finish({ keep: [] });
