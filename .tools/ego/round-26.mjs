const fsp = await import("node:fs/promises");
const task = await taskSpace("reference sheet retry2");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 90000 }); } catch (e) { console.log("goto:", String(e).slice(0, 80)); }
await page.waitForTimeout(15000);
try {
  const res = await page.cdp("Page.captureScreenshot", { format: "jpeg", quality: 55, fromSurface: false });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/retry-1.jpg", Buffer.from(res.data, "base64"));
  console.log("jpeg ok", res.data.length);
} catch (e) { console.log("jpeg err", String(e).slice(0, 150)); }
await task.finish({ keep: [] });
