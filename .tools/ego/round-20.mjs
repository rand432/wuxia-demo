const fsp = await import("node:fs/promises");
const task = await taskSpace("reference ex cards");
const page = task.page("p1");
await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 60000 });
await page.waitForTimeout(9000);
await page.mouse.move(600, 620);
for (let i = 0; i < 10; i++) {
  const res = await page.cdp("Page.captureScreenshot", { format: "png" });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/exref-" + i + ".png", Buffer.from(res.data, "base64"));
  console.log("shot", i);
  await page.mouse.wheel(0, 900);
  await page.waitForTimeout(1600);
}
await task.finish({ keep: [] });
