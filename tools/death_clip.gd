extends SceneTree
const Iso := preload("res://tools/test_isolation.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
var b = null
var t := 0.0
var victim = null
var killed := false

func _initialize() -> void:
	var e := Iso.verify()
	if e != "":
		print("[DEATH] REJECT " + e); quit(2); return
	seed(20261116); LS.ensure_loaded(); LS.current_level = 10
	b = Battle.instantiate(); root.add_child(b)

func _process(dt: float) -> bool:
	t += dt
	if b == null or b._core == null or not b.is_inside_tree(): return true
	if b._tut != null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut", null)
	var c = b._core
	c.intro_wait = 0.0; c.running = true
	c.hero["hp"] = 100000.0; c.hero["hp_max"] = 100000.0
	if victim == null and t > 0.4:
		victim = c._spawn_foe("normal", 1.0, 1.0)
		victim["x"] = 360.0; victim["y"] = 380.0; victim["stop"] = 60.0
		print("[DEATH][TEST] spawn")
	if not killed and t > 2.0:
		killed = true
		c._apply_dmg(victim, 999999.0, "真实")
		c._kill_foe(victim)
		print("[DEATH][TEST] kill t=2")
	if t >= 4.0: quit(0)
	return false
