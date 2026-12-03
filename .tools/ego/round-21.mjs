const fsp = await import("node:fs/promises");
const task = await taskSpace("reference egg tabs");
const page = task.page("p1");
const tabs = [["xucb9d","skill2"],["nedzfh","divine"]];
for (const [tab, name] of tabs) {
  await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=" + tab + "&nlc=1", { timeout: 60000 });
  await page.waitForTimeout(8000);
  const res = await page.cdp("Page.captureScreenshot", { format: "png" });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/tab-" + name + ".png", Buffer.from(res.data, "base64"));
  console.log(name, "ok");
}
await task.finish({ keep: [] });
