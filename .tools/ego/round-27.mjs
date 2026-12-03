const task = await taskSpace("reference sheet eval");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=stg0yc&nlc=1", { timeout: 90000 }); } catch (e) { console.log("goto:", String(e).slice(0, 60)); }
await page.waitForTimeout(12000);
try {
  const out = await page.evaluate(() => {
    const keys = Object.keys(window).filter((k) => /sheet|doc|client|data|pad|wb/i.test(k)).slice(0, 40);
    return { ready: document.readyState, keys, text: document.body ? document.body.innerText.slice(0, 300) : "" };
  });
  console.log(JSON.stringify(out).slice(0, 800));
} catch (e) { console.log("eval err", String(e).slice(0, 200)); }
await task.finish({ keep: [] });
