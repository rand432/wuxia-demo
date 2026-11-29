extends SceneTree
const Iso := preload("res://tools/test_isolation.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
var b = null
var t := 0.0
var lv := 10
var boss = null
var killed := false
var spawned := false

func _initialize() -> void:
	var e := Iso.verify()
	if e != "":
		print("[END_CLIP] REJECT " + e); quit(2); return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="): lv = int(arg.get_slice("=", 1))
	seed(20261116)
	LS.ensure_loaded(); LS.current_level = lv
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
	c.set_process(true)
	if not spawned and t > 0.25:
		spawned = true
		c.set_wave(LS.waves())
		c.wave_reset_quota()
		c._wave_spawned = c._wave_quota
		c.boss_required = true
		c.start_boss(LS.boss_tier(), "")
		b._boss_spawned = true
		boss = c._boss_foe(false)
		print("[END_CLIP][TEST] 受控末段 lv=", lv, " boss=", boss.get("hp", 0))
	elif boss != null and not killed:
		if t > 1.2 and t < 7.0:
			c._apply_dmg(boss, 30.0, "真实")
		if t > 7.0:
			boss["hp"] = 1.0
			c._apply_dmg(boss, 999999.0, "真实")
			c._kill_foe(boss)
			killed = true
			print("[END_CLIP][TEST] boss killed t=", t)
	if t >= 13.0:
		quit(0)
	return false
