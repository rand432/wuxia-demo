extends SceneTree
const Iso := preload("res://tools/test_isolation.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const GS := preload("res://shared/game_state.gd")
var b = null
var t := 0.0
var lv := 6
var blades := 1
var spawned := false
var marks := [2.0, 10.0, 20.0, 30.0]
var mi := 0
var next_cast := 2.0
var cast_i := 0
var peak_blades := 0
var ram_frames := 0

func _initialize() -> void:
	var e := Iso.verify()
	if e != "":
		print("[SKILL_MATCH] REJECT " + e); quit(2); return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="): lv = int(arg.get_slice("=", 1))
		if arg.begins_with("--blades="): blades = int(arg.get_slice("=", 1))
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
	if not spawned and t > 0.6:
		spawned = true
		b._no_ui = false
		c.hero["hp"] = 100000.0
		c.hero["hp_max"] = 100000.0
		b._mp = 2000.0
		c.attr_set_base("mp", 2000.0)
		b._grant_ancestor("qingluan")
		b._grant_ancestor("gundilong")
		for aid in ["qingluan", "gundilong"]:
			if b.SKILL_DEFS.has(aid):
				var sk: Dictionary = b.SKILL_DEFS[aid].duplicate()
				sk.merge({"aid": aid, "cd_t": 0.0}, true)
				b._skills.append(sk)
		if blades > 1:
			b._anc_mod["qingluan"] = {"knife": blades - 1, "volley": 1.0, "pierce": 2.0}
		for i in 26:
			c._spawn_foe("normal", 1.0, 1.0)
		c.spawn_challenge(1, 2)
		c.spawn_challenge(4, 1)
		print("[SKILL_MATCH][TEST] level=%d blades=%d gods=qingluan+gundilong" % [lv, blades])
	peak_blades = maxi(peak_blades, b._fx_front.skill_blades.size())
	if b._hero_token != null and b._hero_token._ram_roll >= 0.0:
		ram_frames += 1
	if t > next_cast and b._skills.size() > 0:
		next_cast += 4.0
		b._cast_skill(cast_i % b._skills.size())
		cast_i += 1
		print("[SKILL_MATCH][TEST] cast t=%.1f idx=%d" % [t, (cast_i - 1) % b._skills.size()])
	if mi < marks.size() and t > float(marks[mi]):
		mi += 1
		print("[SKILL_MATCH] t=%.1f blades=%d ram=%.1f pending=%d" % [t, b._fx_front.skill_blades.size(), b._hero_token._ram_roll, b._hero_token._pending_skill_poses.size()])
	if t >= 35.0:
		print("[SKILL_MATCH] peak_blades=%d ram_frames=%d casts=%d" % [peak_blades, ram_frames, cast_i])
		quit(0)
	return false
