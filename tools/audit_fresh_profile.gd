extends SceneTree
# 新号冒烟：没有任何存档时，四个局外页面能打开、第一关能进、开局状态正确。
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const SeriesProgress := preload("res://shared/series_progress.gd")

const FILES := ["user://progress.cfg", "user://level_state.cfg", "user://curio.cfg", "user://forge.cfg", "user://reward_pending.cfg", "user://opening.cfg", "user://series.cfg", "user://chapters.cfg"]
var _backup := {}

func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").ends_with("wuxia-regression"):
		quit(2)
		return
	call_deferred("_run")

func _restore() -> void:
	for f in FILES:
		if _backup.has(f):
			var fp := FileAccess.open(f, FileAccess.WRITE)
			if fp != null:
				fp.store_buffer(_backup[f])
				fp.close()
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

func _fail(msg: String) -> void:
	_restore()
	push_error("AUDIT FAIL: " + msg)
	quit(1)

func _run() -> void:
	for f in FILES:
		if FileAccess.file_exists(f):
			_backup[f] = FileAccess.get_file_as_bytes(f)
	for f in FILES:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	# 四个局外页面都要能开
	for n in ["main_home", "character_home", "curio_home", "partner_home"]:
		var path := "res://menu/" + str(n) + ".tscn"
		if change_scene_to_file(path) != OK:
			_fail("cannot load " + path)
			return
		await scene_changed
		for i in 4:
			await process_frame
		if current_scene == null or current_scene.scene_file_path != path:
			_fail("scene not settled: " + path)
			return
	# 新档第一关
	LS.ensure_loaded()
	if LS.max_unlocked != 1 or LS.current_level != 1:
		_fail("fresh state wrong: unlocked=%d level=%d" % [LS.max_unlocked, LS.current_level])
		return
	if change_scene_to_packed(Battle) != OK:
		_fail("cannot load battle")
		return
	await scene_changed
	var b = current_scene
	for i in 4:
		await process_frame
	if b == null or b._core == null:
		_fail("battle not ready")
		return
	b.set_process(false)
	b._core.set_process(false)
	b._run_time = 1.0
	b._tick_opening_hints()
	if b._soft_hint_key != "l1_soft_draw" or b._soft_hint_label.get_parent() != b._draw_tile.get_parent():
		_fail("L1 draw hint must appear next to the actionable draw button")
		return
	await _capture_hint("l1-draw-hint")
	var attack_before := float(b._core.attr_final("atk"))
	var crystal_before := int(b._crystal)
	var draw_cost := int(b._draw_cost())
	b._draw_tile.pressed.emit()
	var first_choices := {}
	for card in b._draw_cards:
		first_choices[card.data.get("series", "")] = card
	if not b._draw_open or b._crystal != crystal_before - draw_cost or first_choices.size() != 3 or not first_choices.has_all(["atk", "def", "hp"]):
		_fail("L1 first paid draw must offer three distinct growth choices at the normal price")
		return
	b._show_draw(false)
	b._draw_tile.pressed.emit()
	if b._crystal != crystal_before - draw_cost or b._draw_paid_count != 1:
		_fail("reopening the first draw must preserve the offer and charge only once")
		return
	b._on_draw_pick(first_choices["atk"])
	await create_timer(0.8).timeout
	if b._draw_open or not is_equal_approx(float(b._core.attr_final("atk")), attack_before + 1.0):
		_fail("selecting the L1 attack card must close the window and immediately grant +1 attack")
		return
	b._add_card("atk_0_1")
	b._add_card("atk_0_2")
	if not is_equal_approx(float(b._core.attr_final("atk")), attack_before + 3.0):
		_fail("first card must not grant attack twice on synthesis")
		return
	if b._str_tile.visible:
		_fail("L1 strengthening should wait for the first affordable purchase")
		return
	b._add_wen(b._str_cost())
	b._tick_opening_hints()
	if not b._str_tile.visible or not LS.tutorial_was_done("l1_soft_str") or b._soft_hint_key != "l1_soft_str":
		_fail("L1 strengthening and its optional hint must unlock before wave clear when affordable")
		return
	await _capture_hint("l1-strength-hint")
	b._wen = 2000
	b._str_tile.pressed.emit()
	if b._str_lv != 1 or b._tut.visible or b._tutorial_paused:
		_fail("L1 first strengthening must not open a tutorial")
		return
	for i in 9:
		b._on_str_tile()
	if b._str_lv != 10 or not b._str_layer.visible or b._tut.visible or b._tutorial_paused:
		_fail("L1 tenth strengthening must offer the actual reward without a tutorial")
		return
	if b._combined.is_empty() or b._merge_layers.is_empty():
		_fail("L1 must play the real synthesis animation")
		return
	await create_timer(1.8).timeout
	if b._tut.visible or b._tutorial_paused or LS.tutorial_was_done("l1_tot"):
		_fail("L1 synthesis must finish without a tutorial")
		return
	b._soft_hint(b._draw_tile, "花灵晶抽取本局卡牌", "probe_draw_hint")
	var draw_hint: Label = b._soft_hint_label
	b._soft_hint(b._str_tile, "花文钱提升本局属性", "probe_strength_hint")
	if draw_hint == null or draw_hint.visible or b._soft_hint_label.get_parent() != b._lower_hud:
		_fail("only one hint should be visible next to its bottom bar control")
		return
	LS.current_level = 2
	b._maybe_level_button_tutorial()
	if b._tut.visible or b._tutorial_paused or LS.tutorial_was_done("l2_draw"):
		_fail("L2 must not repeat the seen L1 draw hint")
		return
	LS.current_level = 4
	change_scene_to_packed(Battle)
	await scene_changed
	await process_frame
	b = current_scene
	b.set_process(false)
	b._core.set_process(false)
	if b._soft_hint_label == null or b._tut.visible or b._tutorial_paused:
		_fail("L4 should explain challenges without pausing combat")
		return
	b._hide_soft_hint()
	b._maybe_level_button_tutorial()
	if b._soft_hint_label != null:
		_fail("already seen introduction should not repeat")
		return
	LS.current_level = 9
	LS.chapter_run = 1
	change_scene_to_packed(Battle)
	await scene_changed
	b = current_scene
	b.set_process(false)
	b._core.set_process(false)
	if LS.crack_available() or b._pool.has("ip_cq_c1") or b._pool.has("ip_bk_hero2"):
		_fail("series starters must stay out of an uncleared L9")
		return
	b._end_run(true)
	if b._result_save_pending or not SeriesProgress.is_unlocked("ip_chuanqi") or not SeriesProgress.is_unlocked("ip_baokemeng"):
		_fail("L9 result must persist both series starters")
		return
	var next: Button
	for btn in b._result_layer.find_children("*", "Button", true, false):
		if btn.text == "下一章":
			next = btn
			break
	if next == null:
		_fail("L9 result must offer the experience chapter")
		return
	if DisplayServer.get_name() != "headless":
		await create_timer(0.65).timeout
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://../teaching-complete.png") != OK:
			_fail("could not save chapter transition screenshot")
			return
	next.pressed.emit()
	await scene_changed
	if current_scene.scene_file_path == "res://menu/loading.tscn":
		await scene_changed
	b = current_scene
	await process_frame
	if LS.chapter_run != 2 or LS.chapter_level != 1 or not b._pool.has("ip_cq_c1") or not b._pool.has("ip_bk_hero2"):
		_fail("chapter 2 normal entry must include both starter cards in its draw pool")
		return
	_restore()
	print("PASS: fresh profile, nonblocking hints, L9 settlement and normal chapter 2 series pool")
	quit(0)

func _capture_hint(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://../" + name + ".png") != OK:
		_fail("could not save " + name)
