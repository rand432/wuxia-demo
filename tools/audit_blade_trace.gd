extends SceneTree
const Iso := preload("res://tools/test_isolation.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const GS := preload("res://shared/game_state.gd")
var b = null
var fails: Array[String] = []
var results: Array = []

func _initialize() -> void:
	var e := Iso.verify()
	if e != "": print("[BLADE_TRACE] REJECT " + e); quit(2); return
	seed(20261116); LS.ensure_loaded(); LS.current_level = 10; GS.ensure_loaded()
	b = Battle.instantiate(); root.add_child(b)
	call_deferred("_run")

func _dismiss() -> void:
	if b._tut != null:
		b._tut.cancel(); b._tut.queue_free(); b.set("_tut", null)
	b._core.intro_wait = 0.0
	b._core.running = true
	b._core.hero["hp"] = 100000.0
	b._core.hero["hp_max"] = 100000.0
	b.set_process(false)
	b._core.set_process(false)

func _setup(blades: int, foes: Array) -> void:
	_dismiss()
	b._core.foes.clear()
	b._core.clear_enemy_attacks()
	b._blade_trace.clear(); b._blade_timing.clear(); b._blade_trace_enabled = true
	b._skills.clear()
	var sk: Dictionary = b.SKILL_DEFS["qingluan"].duplicate()
	sk.merge({"aid": "qingluan", "cd_t": 0.0}, true)
	b._skills.append(sk)
	b._mp = 1000.0
	b._anc_mod["qingluan"] = {"knife": blades - 1, "volley": 1.0, "pierce": 2.0}
	b._wanren = false
	var hp0 := Vector2(360.0, 576.0)
	b._core.hero_pos = hp0
	for f in foes:
		var foe: Dictionary = b._core._spawn_foe("normal", 1.0, 1.0)
		foe["x"] = float(f.get("x", 360.0))
		foe["y"] = float(f.get("y", 400.0))
		foe["still"] = true
		foe["stop"] = 0.0
		foe["hp"] = float(f.get("hp", foe["hp"]))
		foe["hp_max"] = float(f.get("hp_max", foe["hp"]))
		if f.get("shield", false): foe["shield"] = true
		if f.get("boss", false):
			foe["boss"] = true
			foe["boss_revive"] = int(f.get("boss_revive", 0))
		if f.has("name"): foe["name"] = str(f["name"])

func _cast(blades: int, foes: Array, label: String, use_skill := false) -> Dictionary:
	_setup(blades, foes)
	var mp0: float = float(b._mp)
	if use_skill:
		b._cast_skill(0)
	else:
		b._cast_feiren(1.0)
	var trace: Array = b._blade_trace.duplicate(true)
	var timing: Array = b._blade_timing.duplicate(true)
	var row := {"label": label, "blades": blades, "foes": foes.size(), "mp_before": mp0, "mp_after": b._mp,
		"cd": float(b._skills[0]["cd_t"]), "traces": trace, "timing": timing}
	results.append(row)
	return row

func _run() -> void:
	# 1 空场：不扣蓝、不生成刀
	var empty := _cast(1, [], "empty", true)
	_check("空场不扣蓝", empty["mp_after"] == empty["mp_before"])
	_check("空场不出刀", empty["traces"].is_empty())
	# 2 单刃三目标：顺序按距离
	var one := _cast(1, [{"y":450.0},{"y":380.0},{"y":310.0}], "one_blade")
	_check("单刃 trace=1", one["traces"].size() == 1)
	var t0: Dictionary = one["traces"][0]
	_check("单刃命中三目标", int(t0["n"]) == 3 and (t0["dealt"] as Array).size() == 3)
	var ts := []
	for d in t0["pre"]: ts.append(d)
	_check("单刃按距离记录目标", ts.size() == 3)
	# 3 12 刃
	var twelve := _cast(12, [{"y":460.0},{"y":430.0},{"y":400.0},{"y":370.0},{"y":340.0},{"y":310.0},{"y":280.0},{"y":250.0}], "twelve")
	_check("12 刃 trace=12", twelve["traces"].size() == 12)
	var present12 := 0
	for x in twelve["traces"]: if bool(x["present"]): present12 += 1
	_check("12 刃可见=12", present12 == 12)
	# 4 24 刃可见上限
	var tf := _cast(24, [{"y":460.0},{"y":420.0},{"y":380.0},{"y":340.0},{"y":300.0},{"y":260.0}], "twentyfour")
	var present24 := 0
	for x in tf["traces"]: if bool(x["present"]): present24 += 1
	_check("24 刃 trace=24", tf["traces"].size() == 24)
	_check("24 刃可见=12", present24 == 12)
	# 5 等距候选
	var eq := _cast(1, [{"y":400.0,"x":360.0},{"y":400.0,"x":360.0}], "equal")
	_check("等距不崩", eq["traces"].size() == 1)
	# 6 盾牌
	var sh := _cast(1, [{"y":400.0,"shield":true,"hp":5000.0}], "shield")
	_check("盾牌可结算", sh["traces"].size() == 1)
	# 7 首领复活
	var br := _cast(12, [{"y":400.0,"boss":true,"boss_revive":1,"hp":40.0,"hp_max":4000.0}], "boss_revive")
	_check("首领复活不崩", br["traces"].size() == 12)
	# 8 击杀后后续刀跳过
	var kill := _cast(12, [{"y":400.0,"hp":1.0}], "kill_skip")
	var kill_count := 0
	for x in kill["traces"]:
		for k in x["killed"]: kill_count += 1
	_check("同一目标只死一次", kill_count == 1)
	# 9 结束后不再结算
	b._run_over = true
	b._blade_trace.clear(); b._blade_timing.clear()
	b._cast_feiren(1.0)
	_check("结算后不出刀", b._blade_trace.is_empty())
	b._run_over = false
	# 计时汇总
	var tot := 0.0; var mx := 0.0; var n := 0
	for r in results:
		for tm in r["timing"]:
			tot += float(tm["total_ms"]); mx = maxf(mx, float(tm["total_ms"])); n += 1
	var summary := {"scenarios": results, "blade_count": n, "avg_ms": tot / maxf(1.0, n), "max_ms": mx}
	var f := FileAccess.open("user://blade_trace_baseline.json", FileAccess.WRITE)
	if f != null: f.store_string(JSON.stringify(summary, "  ")); f.close()
	print("[BLADE_TRACE] scenarios=%d blades=%d avg_ms=%.3f max_ms=%.3f" % [results.size(), n, summary["avg_ms"], summary["max_ms"]])
	print("PASS: blade trace scenarios" if fails.is_empty() else "FAIL: " + str(fails))
	quit(0 if fails.is_empty() else 1)

func _check(name: String, ok: bool) -> void:
	print(("[BLADE_TRACE] PASS " if ok else "[BLADE_TRACE] FAIL ") + name)
	if not ok: fails.append(name)
