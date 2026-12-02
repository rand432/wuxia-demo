const fsp = await import("node:fs/promises");
const task = await taskSpace("tencent sheet inspect");
const page = task.page("p1");
for (const [tab, name] of [["stg0yc","jojo"], ["h6k08e","nav"]]) {
  await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=" + tab + "&nlc=1", { timeout: 60000 });
  await page.waitForTimeout(7000);
  const res = await page.cdp("Page.captureScreenshot", { format: "png" });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/sheet-" + name + ".png", Buffer.from(res.data, "base64"));
  console.log(name, "saved", res.data.length);
}
await task.finish({ keep: [] });
