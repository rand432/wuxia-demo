const fsp = await import("node:fs/promises");
const task = await taskSpace("tencent sheet inspect");
const page = task.page("p1");
await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 60000 });
await page.waitForTimeout(7000);
await page.keyboard.press("Control+f");
await page.waitForTimeout(1200);
await page.keyboard.type("隐藏彩蛋");
await page.waitForTimeout(1500);
for (let i = 0; i < 3; i++) {
  const res = await page.cdp("Page.captureScreenshot", { format: "png" });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/find-hidden-" + i + ".png", Buffer.from(res.data, "base64"));
  console.log("shot", i, res.data.length);
  await page.keyboard.press("Enter");
  await page.waitForTimeout(1500);
}
await task.finish({ keep: [] });
