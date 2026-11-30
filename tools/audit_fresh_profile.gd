extends SceneTree
# 新号冒烟：没有任何存档时，四个局外页面能打开、第一关能进、开局状态正确。
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")

const FILES := ["user://progress.cfg", "user://level_state.cfg", "user://curio.cfg", "user://forge.cfg", "user://reward_pending.cfg", "user://opening.cfg"]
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
	b._on_wave_clear(1)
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
	for i in 3:
		b._add_card("atk_0_%d" % i)
	if b._combined.is_empty() or b._merge_layers.is_empty():
		_fail("L1 must play the real synthesis animation")
		return
	await create_timer(1.8).timeout
	if b._tut.visible or b._tutorial_paused or LS.tutorial_was_done("l1_tot"):
		_fail("L1 synthesis must finish without a tutorial")
		return
	b._soft_hint(b._draw_tile, "花灵晶抽取本局卡牌", "l1_soft_draw")
	var draw_hint: Label = b._soft_hint_label
	b._soft_hint(b._str_tile, "花文钱提升本局属性", "l1_soft_str")
	if draw_hint == null or draw_hint.visible or b._soft_hint_label.get_parent() != b._lower_hud:
		_fail("only one hint should be visible next to its bottom bar control")
		return
	LS.current_level = 2
	b._maybe_level_button_tutorial()
	if b._tut.visible or b._tutorial_paused or LS.tutorial_was_done("l2_draw"):
		_fail("L2 must not repeat the seen L1 draw hint")
		return
	_restore()
	print("PASS: fresh profile opens 4 pages; L1 strengthening and merge stay free of forced hints; L2 does not repeat draw")
	quit(0)
