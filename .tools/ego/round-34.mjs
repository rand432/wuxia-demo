const fsp = await import("node:fs/promises");
const task = await taskSpace("reference sheet scan");
const page = task.page("p1");
try { await page.goto("https://docs.qq.com/sheet/DTXFjSUNhSGdkRnR0?tab=wqn2kx&nlc=1", { timeout: 90000 }); } catch (e) {}
await page.waitForTimeout(12000);
try {
  const out = await page.evaluate(() => {
    const wm = window.SpreadsheetApp.workbook.worksheetManager;
    const ids = wm.getSheetIdList();
    const res = [];
    for (const id of ids) {
      const sh = wm.getSheetBySheetId(id);
      if (!sh) continue;
      let count = 0;
      let sample = [];
      for (let r = 0; r < 120; r++) {
        let line = "";
        for (let c = 0; c < 14; c++) {
          let cell = null;
          try { cell = sh.getCellDataAtPosition(r, c); } catch (e) {}
          const v = cell ? (cell.formattedValue != null ? cell.formattedValue : cell.value) : "";
          if (v != null && String(v) !== "") { count++; line += String(v) + " | "; }
        }
        if (line && sample.length < 3) sample.push(line.slice(0, 200));
      }
      res.push({ id, name: sh.getSheetName ? sh.getSheetName() : "", count, sample });
    }
    return res;
  });
  await fsp.writeFile("D:/1/wuxia-demo/.tools/ego/sheets-scan.json", JSON.stringify(out));
  console.log(JSON.stringify(out.map((x) => ({ id: x.id, name: x.name, cells: x.count }))).slice(0, 1200));
} catch (e) { console.log("err", String(e).slice(0, 200)); }
await task.finish({ keep: [] });
