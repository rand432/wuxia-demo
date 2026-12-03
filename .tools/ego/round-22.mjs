const fsp = await import("node:fs/promises");
const task = await taskSpace("reference egg tabs");
const page = task.page("p1");
await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=nedzfh&nlc=1", { timeout: 90000 });
await page.waitForTimeout(12000);
for (let attempt = 0; attempt < 3; attempt++) {
  try {
    const res = await page.cdp("Page.captureScreenshot", { format: "png" });
    await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/tab-divine.png", Buffer.from(res.data, "base64"));
    console.log("saved", res.data.length);
    break;
  } catch (e) { console.log("retry", attempt); await page.waitForTimeout(3000); }
}
await task.finish({ keep: [] });
