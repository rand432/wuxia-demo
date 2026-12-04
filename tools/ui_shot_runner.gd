extends Control
const Iso := preload("res://tools/test_isolation.gd")
const LS := preload("res://shared/level_state.gd")
const GS := preload("res://shared/game_state.gd")
var scene_path := ""
var out_path := ""
var action := "still"
var target_w := 450
var target_h := 800
var emulate_window := false
var fill_window := false
var skill_id := ""
var family_stars := -1
var radius_add := 0.0
var level := 6

func _ready() -> void:
	var isolation_error := Iso.verify()
	if not isolation_error.is_empty():
		print("[SHOT] REJECT " + isolation_error)
		get_tree().quit(2)
		return
	process_mode = PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scene="): scene_path = arg.get_slice("=", 1)
		if arg.begins_with("--out="): out_path = arg.get_slice("=", 1)
		if arg.begins_with("--action="): action = arg.get_slice("=", 1)
		if arg.begins_with("--emulate="): emulate_window = arg.get_slice("=", 1) == "1"
		if arg.begins_with("--fill="): fill_window = arg.get_slice("=", 1) == "1"
		if arg.begins_with("--skill="): skill_id = arg.get_slice("=", 1)
		if arg.begins_with("--stars="): family_stars = int(arg.get_slice("=", 1))
		if arg.begins_with("--radius-add="): radius_add = float(arg.get_slice("=", 1))
		if arg.begins_with("--level="): level = int(arg.get_slice("=", 1))
		if arg.begins_with("--size="):
			var w := arg.get_slice("=", 1).split("x")
			if w.size() == 2:
				target_w = int(w[0]); target_h = int(w[1])
	if scene_path.is_empty() or out_path.is_empty() or level < 1 or level > 10:
		push_error("需要 --scene 与 --out，关卡必须是 1 到 10")
		get_tree().quit(2)
		return
	LS.ensure_loaded()
	LS.current_level = level
	GS.ensure_loaded()
	var vp := SubViewport.new()
	vp.size = Vector2i(target_w, target_h) if emulate_window else Vector2i(720, 1280)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	add_child(vp)
	var node = null
	if scene_path == "result":
		node = load("res://kushou/result_view.gd").new()
	else:
		node = load(scene_path).instantiate()
	var battle_portrait: bool = node.has_method("_apply_portrait_margin")
	var holder := Control.new()
	holder.size = Vector2(720, 1280)
	if emulate_window:
		var s := minf(float(target_w) / 720.0, float(target_h) / 1280.0)
		holder.scale = Vector2(s, s)
		if fill_window and not battle_portrait:
			holder.size = Vector2(720.0, float(target_h) / s)
			holder.position = Vector2((target_w - 720.0 * s) * 0.5, 0.0)
		else:
			holder.position = Vector2((target_w - 720.0 * s) * 0.5, (target_h - 1280.0 * s) * 0.5)
	vp.add_child(holder)
	holder.add_child(node)
	if node is Control:
		(node as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if emulate_window and battle_portrait:
		node._apply_portrait_margin(maxf(0.0, (float(target_h) / holder.scale.y - 1280.0) * 0.5))
	if scene_path.find("forge_sheet") >= 0 and node.has_method("open"):
		node.open("weapon")
	if node.has_method("_show_god_pick"):
		node._draw_charge = 3
		node._trea_charge = 3
		node._crystal = 999
	if node.has_method("present"):
		node.present({"win": true, "run_time": 228, "wave": 18, "max_wave": 18, "kills": 688,
			"wen": 1234, "crystal": 56, "bonds": 3, "bonds_done": 1})
	if node.has_method("_show_draw") and node.get("_tut") != null:
		var tut = node.get("_tut")
		tut.cancel()
		tut.queue_free()
		node.set("_tut", null)
		node._tutorial_pause(false)
	if fill_window:
		# 长屏试验 B：底栏贴屏幕底，作为 A/B 对照稿；正式入口未接
		var dock: Node = node.get_node_or_null("Dock")
		if dock != null and dock is Control:
			(dock as Control).position.y = holder.size.y - 104.0
	await _wait(600)
	if action.begins_with("merge"):
		var msize := int(action.substr(5))
		var ids: Array = []
		for sid in node._set_cards.keys():
			var cand: Array = node._set_cards[sid]
			if cand.size() == msize and int((node._card_db.get(str(cand[0]), {}) as Dictionary).get("set_size", 0)) == msize:
				ids = cand.duplicate()
				break
		for cid in ids:
			node._cards.append(str(cid))
		node._check_sets()
		await _wait(180)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action in ["b32", "b32_calm"]:
		var core = node._core
		node._no_ui = false if node.get("_no_ui") == null else node._no_ui
		for i in 26:
			core._spawn_foe("normal", 1.0, 1.0)
		if core.has_method("spawn_challenge"):
			core.spawn_challenge(1, 1)
			core.spawn_challenge(4, 1)
		core.start_boss(LS.boss_tier(), "困兽·终焉")
		node._boss_spawned = true
		if action == "b32":
			core._push_float(core.hero_pos.x + 40.0, core.hero_pos.y - 90.0, "格挡", Color(0.72, 0.82, 0.94))
			core._push_float(core.hero_pos.x - 60.0, core.hero_pos.y - 120.0, "盾破！", Color(0.96, 0.82, 0.50), true)
			node._start_hero_dash(Vector2(120, -40))
			await _wait(70)
		else:
			await _wait(400)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return

	if action == "gesture":
		var core = node._core
		core.hero_pos = Vector2(352, 576)
		for i in 2:
			var f: Dictionary = core._spawn_foe("normal", 1.0, 1.0)
			f["x"] = 300.0 + i * 110.0
			f["y"] = 520.0
			f["hp"] = 5000.0
			f["hp_max"] = 5000.0
			f["still"] = true
		core._hero_cd = 0.0
		core.tap_at(Vector2(460, 520), Vector2(260, 520))
		await _wait(140)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "ram":
		var core = node._core
		core.hero_pos = Vector2(352, 560)
		for i in 5:
			var f: Dictionary = core._spawn_foe("normal", 1.0, 1.0)
			f["x"] = 290.0 + i * 40.0
			f["y"] = 485.0
			f["hp"] = 5000.0
			f["hp_max"] = 5000.0
			f["still"] = true
		if family_stars >= 0:
			node._hero_token._ram_roll_scale = 1.35 if family_stars >= 3 else 1.0
		node._draw_charge = 1
		node._pick_god("gundilong")
		node._mp = 999.0
		node._mp_max = 999.0
		node._cast_skill(0)
		await _wait(100)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "char_skill":
		var core = node._core
		core.hero_pos = Vector2(352, 560)
		for i in 3:
			var f: Dictionary = core._spawn_foe("normal", 1.0, 1.0)
			f["x"] = 300.0 + i * 50.0
			f["y"] = 500.0
			f["hp"] = 5000.0
			f["hp_max"] = 5000.0
			f["still"] = true
		if skill_id in ["liuqingqing", "liuqingqing2"]:
			core.hero["hp"] = float(core.hero["hp_max"]) * 0.45
		if radius_add > 0.0:
			node._anc_mod["liuqingqing"] = {"aura": 1.0, "radius_add": radius_add}
			node._anc_mod["mingzhu"] = {"radius_add": radius_add}
		if skill_id == "mingzhu":
			node._draw_charge = 1
			node._pick_god("mingzhu")
			node._mingzhu = true
		else:
			var def: Dictionary = node.SKILL_DEFS[skill_id].duplicate()
			def["aid"] = skill_id
			def["cd_t"] = 0.0
			def["quality"] = 3
			node._skills = [def]
			node._mp = 999.0
			node._mp_max = 999.0
			node._refresh_skill_slots(0.0)
			node._cast_skill(0)
		await _wait(180 if skill_id != "liuqingqing" else 120)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "market":
		node._wen = 999
		node._kills = 999
		node._open_bm()
		await _wait(500)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action in ["l1hint", "l1drawhint", "l1strhint"]:
		var key := "l1_soft_str" if action == "l1strhint" else "l1_soft_draw"
		var deadline := Time.get_ticks_msec() + 18000
		while Time.get_ticks_msec() < deadline:
			var label: Label = node._soft_hint_label
			if node._soft_hint_key == key and is_instance_valid(label) and label.modulate.a >= 0.95:
				break
			await get_tree().process_frame
		if Time.get_ticks_msec() >= deadline:
			push_error("未捕获到指定首关提示：" + key)
			get_tree().quit(1)
			return
		await RenderingServer.frame_post_draw
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "drawwait":
		node._crystal = 999
		node._show_draw(true)
		await _wait(2000)
		await _capture(vp, out_path)
		node._show_draw(false)
		await _wait(120)
		get_tree().quit(0)
		return
	if action == "draw":
		node._show_draw(true)
		await _wait(300)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "god":
		node._show_god_pick()
		await _wait(300)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "trea":
		node._on_trea_tile()
		await _wait(300)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "chal":
		node._toggle_challenge()
		await _wait(300)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "strtile":
		node._str_tile.visible = true
		node._str_lv = 5
		node._wen = node._str_batch_cost() - 100
		node._refresh_str_tile()
		await _wait(120)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "skill":
		var core = node._core
		node._mp = 2000.0
		core.attr_set_base("mp", 2000.0)
		node._grant_ancestor("qingluan")
		node._grant_ancestor("gundilong")
		for aid in ["qingluan", "gundilong"]:
			var sk: Dictionary = node.SKILL_DEFS[aid].duplicate()
			sk.merge({"aid": aid, "cd_t": 0.0}, true)
			node._skills.append(sk)
		node._anc_mod["qingluan"] = {"knife": 11, "volley": 1.0, "pierce": 2.0}
		for i in 12:
			core._spawn_foe("normal", 1.0, 1.0)
		node._cast_skill(0)
		await _wait(300)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "strmenu":
		node._str_tile.visible = true
		node._wen = 5000
		node._str_lv = 1
		node._open_str_menu()
		await _wait(120)
		await _capture(vp, out_path)
		get_tree().quit(0)
		return
	if action == "float":
		if node.get("_core") != null:
			for i in 20:
				node._core._spawn_foe("normal", 1.0, 1.0)
			var fc = node._core.foes[0]
			node._core._push_float(float(fc["x"]), float(fc["y"]) - 44.0, "格挡", Color(0.72, 0.82, 0.94))
			await _wait(120)
			await _capture(vp, out_path.get_basename() + "_mid.png")
			await _wait(200)
			await _capture(vp, out_path.get_basename() + "_end.png")
		if node.get("_core") != null:
			pass
	elif action != "still":
		_trigger(node)
		await _wait(120)
		await _capture(vp, out_path.get_basename() + "_mid.png")
		await _wait(600)
		await _capture(vp, out_path.get_basename() + "_end.png")
	else:
		await _capture(vp, out_path)
	get_tree().quit(0)

func _trigger(node: Node) -> void:
	if not node.has_method("_show_draw") and not node.has_method("_open_trea"):
		return
	match action:
		"draw": node._show_draw(true)
		"treasure": node._open_trea()
		"god": node._show_god_pick()
		"curio": node._show_curio_detail()
		_: pass

func _wait(ms: int) -> void:
	await get_tree().create_timer(float(ms) / 1000.0).timeout

func _capture(vp: SubViewport, path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var scaled := img
	if not emulate_window:
		if img.get_width() != 720:
			img.resize(720, 1280, Image.INTERPOLATE_BILINEAR)
		scaled = _fit(img, target_w, target_h)
	scaled.save_png(path)
	print("[SHOT] " + path + " " + str(scaled.get_width()) + "x" + str(scaled.get_height()) + " from " + str(img.get_width()) + "x" + str(img.get_height()))

func _fit(src: Image, w: int, h: int) -> Image:
	var scale := minf(float(w) / 720.0, float(h) / 1280.0)
	var cw := maxi(1, int(round(720.0 * scale)))
	var ch := maxi(1, int(round(1280.0 * scale)))
	var resized := src.duplicate()
	resized.resize(cw, ch, Image.INTERPOLATE_BILINEAR)
	if cw == w and ch == h:
		return resized
	var canvas := Image.create(w, h, false, src.get_format())
	canvas.fill(Color(0, 0, 0, 1))
	canvas.blit_rect(resized, Rect2i(0, 0, cw, ch), Vector2i((w - cw) / 2, (h - ch) / 2))
	return canvas
