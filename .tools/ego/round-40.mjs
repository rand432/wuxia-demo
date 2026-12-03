const fsp = await import("node:fs/promises");
const task = await taskSpace("reference jojo dump");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(9000);
const tabs = ["JOJOの奇妙冒险", "星尘斗士"];
for (const name of tabs) {
  try {
    await page.click("text=" + name, { timeout: 15000 });
    await page.waitForTimeout(7000);
    const out = await page.evaluate(() => {
      const wm = window.SpreadsheetApp.workbook.worksheetManager;
      const sh = wm.getSheetBySheetId(wm.activeSheetId);
      const rows = [];
      for (let r = 0; r < 60; r++) {
        const row = [];
        for (let c = 0; c < 10; c++) {
          let cell = null;
          try { cell = sh.getCellDataAtPosition(r, c); } catch (e) {}
          const raw = cell ? (cell.value != null ? cell.value : (cell.formattedValue && cell.formattedValue.value)) : "";
          row.push(raw == null ? "" : String(raw).replace(/\s+/g, " "));
        }
        if (row.some((x) => x !== "")) rows.push(row.join(" | "));
      }
      return { id: wm.activeSheetId, rows };
    });
    await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/tab-" + name.replace(/[^\w]/g, "_") + ".json", JSON.stringify(out));
    console.log("==", name, out.id, "rows:", out.rows.length);
    console.log(out.rows.slice(0, 14).join(String.fromCharCode(10)).slice(0, 1500));
  } catch (e) { console.log(name, "err", String(e).slice(0, 100)); }
}
await task.finish({ keep: [] });
