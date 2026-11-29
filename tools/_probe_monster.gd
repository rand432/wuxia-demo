extends SceneTree
const Iso := preload("res://tools/test_isolation.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const GS := preload("res://shared/game_state.gd")
var b = null
var t := 0.0
var lv := 6
var spawned := false
var killed := false

func _initialize() -> void:
	var e := Iso.verify()
	if e != "":
		print("[MONSTER] REJECT " + e); quit(2); return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="): lv = int(arg.get_slice("=", 1))
	seed(20261116)
	LS.ensure_loaded(); LS.current_level = lv
	GS.ensure_loaded()
	b = Battle.instantiate(); root.add_child(b)

func _process(dt: float) -> bool:
	t += dt
	if b == null or b._core == null or not b.is_inside_tree():
		return true
	if b._tut != null:
		b._tut.cancel(); b._tut.queue_free(); b.set("_tut", null)
	var c = b._core
	c.intro_wait = 0.0
	c.running = true
	c.hero["hp"] = 100000.0
	c.hero["hp_max"] = 100000.0
	if not spawned and t > 0.6:
		spawned = true
		var xs := [110.0, 210.0, 310.0, 410.0, 510.0, 610.0]
		for i in 6:
			var f: Dictionary = c._spawn_foe("normal", 1.0, 1.0)
			f["x"] = xs[i]
			f["y"] = 360.0 + (i % 2) * 26.0
			f["stop"] = 60.0
			if i == 0: f["ranged"] = true
			if i == 1: f["mage"] = true
			if i == 2: f["shield"] = true
			if i == 3: f["brute"] = true
		for ci in 5:
			c.spawn_challenge(ci, 1)
		var chals := []
		for fc in c.foes:
			if fc.has("chal"):
				chals.append(fc)
		for idx in chals.size():
			chals[idx]["x"] = 90.0 + float(idx) * 130.0
			chals[idx]["y"] = 135.0 + float(idx % 2) * 28.0
			chals[idx]["stop"] = 400.0
		c.start_boss(LS.boss_tier(), "困兽·终焉")
		b._boss_spawned = true
		for f2 in c.foes:
			if bool(f2.get("boss", false)): f2["y"] = 270.0; f2["x"] = 360.0
		print("[MONSTER][TEST] level=%d types=normal/ranged/mage/shield/brute/chal0-4/boss" % lv)
	if not killed and t > 8.0:
		killed = true
		var victims := []
		for f3 in c.foes:
			if bool(f3.get("boss", false)): continue
			if victims.size() >= 3: break
			victims.append(f3)
		for v in victims:
			c._apply_dmg(v, 999999.0, "真实")
			c._kill_foe(v)
		print("[MONSTER][TEST] killed 3 t=8")
	if t >= 16.0:
		quit(0)
	return false
