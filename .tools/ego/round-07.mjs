const spaces = await listTaskSpaces();
console.log(JSON.stringify(spaces));
for (const s of spaces) {
  if ((s.name || "").includes("tencent")) {
    const task = await taskSpace(s.id);
    await task.finish({ keep: [] });
    console.log("finished", s.id);
  }
}
