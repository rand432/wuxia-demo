const fsp = await import("node:fs/promises");
const spaces = await listTaskSpaces();
console.log(JSON.stringify(spaces));
const s = spaces.find((x) => (x.name || "").includes("tencent"));
let task;
if (s.ownership === "user") task = await takeOverTaskSpace(s.id);
else if (s.ownership === "agentDelegatedToUser") task = await takeOverTaskSpace(s.id);
else task = await taskSpace(s.id);
const pages = await task.pages();
const page = pages[0] || (await task.adopt((await task.tabs())[0].page));
console.log("page:", page.label, await page.url());
await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 60000 });
await page.waitForTimeout(8000);
await page.mouse.move(600, 620);
for (let i = 0; i < 6; i++) {
  const res = await page.cdp("Page.captureScreenshot", { format: "png" });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/scroll2-" + i + ".png", Buffer.from(res.data, "base64"));
  console.log("shot", i);
  await page.mouse.wheel(0, 750);
  await page.waitForTimeout(1800);
}
await task.finish({ keep: [] });
