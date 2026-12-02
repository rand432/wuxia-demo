extends SceneTree
const Core := preload("res://kushou/kushou_battle.gd")
const Audio := preload("res://shared/audio.gd")
const AttackFx := preload("res://kushou/attack_fx.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")

func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").ends_with("wuxia-regression"):
		quit(2)
		return
	call_deferred("_run")

func _audit_trails() -> bool:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(320, 200)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	var background := ColorRect.new()
	background.size = Vector2(viewport.size)
	background.color = Color(0.08, 0.07, 0.06)
	viewport.add_child(background)
	var fx := AttackFx.new()
	fx.front = true
	viewport.add_child(fx)
	fx.set_process(false)
	fx.spawn_skill_trail(Vector2(80, 40), Vector2(80, 40), Color.SKY_BLUE, 12.0)
	fx.spawn_skill_trail(Vector2(120, 40), Vector2(120.0001, 40), Color.SKY_BLUE, 12.0)
	fx.spawn_skill_trail(Vector2(60, 80), Vector2(260, 80), Color.SKY_BLUE, 6.5)
	fx.spawn_skill_trail(Vector2(60, 120), Vector2(260, 120), Color.SKY_BLUE, 0.0)
	fx.spawn_skill_trail(Vector2(60, 160), Vector2(260, 160), Color.SKY_BLUE, 6.5)
	fx.skill_trails.back()["age"] = 0.23999
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	return image.get_pixel(80, 40).b > 0.4 and image.get_pixel(120, 40).b > 0.4 and \
		image.get_pixel(180, 80).b > 0.4 and image.get_pixel(180, 120).b > 0.4 and \
		image.get_pixel(240, 160).b < 0.12

func _audit_number_edges() -> bool:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(320, 200)
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	var fx := AttackFx.new()
	fx.front = true
	fx.size = Vector2(viewport.size)
	fx.clip_contents = true
	viewport.add_child(fx)
	fx.set_process(false)
	fx.spawn_hit(Vector2(1, 49), 36, 172560, false, true)
	fx.spawn_hit(Vector2(319, 65), 36, 9864321, true)
	assert(fx.nums.size() == 2)
	fx.hits.clear()
	for number in fx.nums:
		number["t"] = 0.27
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	var left_count := 0
	var right_count := 0
	for y in 75:
		for x in viewport.size.x:
			if image.get_pixel(x, y).r < 0.55:
				continue
			if y < 4 or x < 4 or x >= viewport.size.x - 4:
				return false
			if x < viewport.size.x / 2:
				left_count += 1
			else:
				right_count += 1
	return left_count > 70 and right_count > 70

func _field_gesture(start: Vector2, end: Vector2, touch := false) -> void:
	for pressed in [true, false]:
		var point := start if pressed else end
		if touch:
			_field_touch(point, pressed)
			if pressed and start != end:
				var drag := InputEventScreenDrag.new()
				drag.position = root.get_stretch_transform() * end
				drag.relative = drag.position - root.get_stretch_transform() * start
				Input.parse_input_event(drag)
		else:
			_field_mouse(point, pressed)
	if touch:
		Input.flush_buffered_events()

func _field_touch(point: Vector2, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_stretch_transform() * point
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)

func _field_mouse(point: Vector2, pressed: bool) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	motion.button_mask = 0 if pressed else MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	var button := InputEventMouseButton.new()
	button.position = point
	button.global_position = point
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	root.push_input(button, true)

func _audit_field_gestures() -> void:
	LS.ensure_loaded()
	LS.max_unlocked = 6
	LS.current_level = 6
	var battle = Battle.instantiate()
	root.add_child(battle)
	battle.set_process(false)
	battle._core.set_process(false)
	await create_timer(0.55).timeout
	battle._tut.cancel()
	battle._tutorial_pause(false)
	battle.set_process(false)
	var core = battle._core
	core.set_process(true)
	core.intro_wait = 0.0
	core._last_quota_wave = core.wave
	core._spawn_left = 0
	core._process(1.0 / 60.0)
	core._process(1.0 / 60.0)
	core._hero_cd = 0.0
	core.skill["splash"] = 3
	core.attr_set_base("crit", 0.0)
	assert(core.splash_radius() > 0.0)
	var hero: Vector2 = core.hero_pos
	var transform: Transform2D = core.get_global_transform()
	var foes: Array[Dictionary] = []
	for offset in [Vector2(-24, -63), Vector2(24, -63)]:
		var foe: Dictionary = core._spawn_foe()
		foe["x"] = hero.x + offset.x
		foe["y"] = hero.y + offset.y
		foe["hp"] = 10000.0
		foe["hp_max"] = 10000.0
		foe["shield"] = false
		foes.append(foe)
	var counts := [0, 0, 0]
	core.hero_gesture_slash.connect(func(_at, _direction, _striking): counts[0] += 1)
	core.hero_attack.connect(func(): counts[1] += 1)
	core.hero_foe_hit.connect(func(_foe, _damage, _crit, _heavy): counts[2] += 1)
	var empty := transform * (hero + Vector2(145, -160))
	var first := transform * (hero + Vector2(-24, -77))
	var second := transform * (hero + Vector2(24, -77))
	_field_mouse(first, true)
	battle._show_exit(true)
	battle._show_exit(false)
	_field_mouse(first, false)
	assert(counts == [0, 0, 0], "closing a modal must discard the held press")
	_field_mouse(first, true)
	core.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_field_mouse(first, false)
	assert(counts == [0, 0, 0], "losing focus must discard the held press")
	_field_mouse(first, true)
	core.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_field_mouse(first, false)
	assert(counts == [0, 0, 0], "entering the background must discard the held press")
	_field_mouse(first, true)
	battle._show_draw(true)
	battle._show_draw(false)
	_field_mouse(first, false)
	assert(counts == [0, 0, 0], "opening and closing a paid draw must discard the held press")
	var hud_point: Vector2 = battle._draw_tile.get_global_rect().get_center()
	_field_mouse(hud_point, true)
	_field_mouse(first, false)
	assert(counts == [0, 0, 0] and not battle._draw_open, "holding a HUD button then releasing in combat must not launch either action")
	_field_mouse(first, true)
	_field_mouse(hud_point, false)
	assert(counts == [0, 0, 0] and not battle._draw_open, "a battlefield press released over the HUD must not launch either action")
	foes[0]["hp"] = 0.0
	assert(not is_same(core.foe_at(transform.affine_inverse() * first), foes[0]))
	assert(not is_same(core._swipe_target(transform.affine_inverse() * first, transform.affine_inverse() * second), foes[0]))
	foes[0]["hp"] = 10000.0
	_field_gesture(empty, empty)
	_field_gesture(empty, empty)
	assert(counts == [1, 0, 0] and core._hero_cd == 0.0 and battle._frame_fx_live > 0)
	_field_gesture(first, first)
	assert(counts == [2, 1, 0] and is_same(core._hero_pending, foes[0]),
		"near click %s hover=%s" % [counts, root.gui_get_hovered_control()])
	_field_gesture(second, second)
	assert(counts == [2, 1, 0])
	for frame in 12:
		core._hitstop = 0.0
		core._process(1.0 / 60.0)
	assert(counts == [2, 1, 1] and float(foes[1]["hp"]) == 10000.0, "manual click must suppress splash")
	core._hero_cd = 0.0
	core._hitstop = 0.0
	battle._show_exit(true)
	_field_gesture(first, second)
	assert(counts == [2, 1, 1])
	battle._show_exit(false)
	# 从右侧扫过两只怪，只对路径先经过的右怪起手。
	_field_gesture(second, first)
	assert(counts == [3, 2, 1] and is_same(core._hero_pending, foes[1]))
	for frame in 12:
		core._hitstop = 0.0
		core._process(1.0 / 60.0)
	assert(counts == [3, 2, 2] and float(foes[1]["hp"]) < 10000.0 and core.hero_pos == hero,
		"swipe counts=%s hp=%s hero=%s pending=%s" % [counts, foes[1]["hp"], core.hero_pos, core._hero_pending_t])
	if DisplayServer.get_name() != "headless":
		core._hero_cd = 0.0
		core._hitstop = 0.0
		_field_touch(first, true)
		Input.flush_buffered_events()
		_field_touch(first, false, true)
		Input.flush_buffered_events()
		assert(counts == [3, 2, 2] and core._gesture_start == Vector2.INF, "canceled touch must not attack")
		_field_gesture(first, second, true)
		assert(counts == [4, 3, 2] and is_same(core._hero_pending, foes[0]),
			"raw touch counts=%s hover=%s transform=%s" % [counts, root.gui_get_hovered_control(), root.get_stretch_transform()])
		for frame in 12:
			core._hitstop = 0.0
			core._process(1.0 / 60.0)
		core._hero_cd = 0.0
		core._hitstop = 0.0
		_field_gesture(second, second, true)
		assert(counts == [5, 4, 3] and is_same(core._hero_pending, foes[1]), "raw touch tap must start only one swing")
		print("PASS: touch tap and swipe each start a single-target swing")
		core.set_process(false)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://../gesture-ink.png") == OK)
	print("PASS: GUI click and swipe, ink frames, one hit with splash equipped, modal shielding and shared cooldown")
	battle.queue_free()
	await process_frame

func _run() -> void:
	for scenario in [{"aspd": 1.0}, {"aspd": 2.0}, {"aspd": 5.0}, {"aspd": 5.0, "boost": true}]:
		var multiplier: float = scenario["aspd"]
		var core := Core.new()
		root.add_child(core)
		core.size = Vector2(720, 760)
		core.set_process(false)
		core.setup({"atk": 100.0, "hp_max": 1000000.0, "mp_max": 100.0, "aspd": multiplier})
		core.attr_set_base("crit", 0.0)
		if scenario.get("boost", false):
			core.skill["aspd"] = 5
			core._p_aspd = 5.0
			core.hero["curio_aspd"] = 0.25
		core._spawn_foe()
		var foe: Dictionary = core.foes.back()
		foe["hp_max"] = 1000.0
		foe["hp"] = 1000000.0
		foe["shield"] = false
		core._last_quota_wave = core.wave
		core._spawn_t = 999.0
		core._spawn_left = 0
		core.intro_wait = 0.0
		core.running = true
		var counts := {"starts": 0, "hits": 0}
		core.hero_attack.connect(func(): counts["starts"] += 1)
		core.hero_foe_hit.connect(func(_f, _d, _c, _h): counts["hits"] += 1)
		for frame in range(120):
			foe["x"] = core.hero_pos.x
			foe["y"] = core.hero_pos.y - 40.0
			core._hitstop = 0.0 # 隔离顿帧；验证游戏时间内的起手/命中完整配对。
			core._process(1.0 / 60.0)
		assert(counts["starts"] >= 3)
		assert(counts["hits"] >= counts["starts"] - 1, "aspd=%s starts=%s hits=%s" % [multiplier, counts["starts"], counts["hits"]])
		assert(counts["hits"] <= counts["starts"])
		core.queue_free()
		await process_frame
	print("PASS: normal/2x/5x and temporary boosted attack starts resolve once; no overwrite of pending strike")
	await _audit_field_gestures()
	if DisplayServer.get_name() != "headless":
		var trail_visible := await _audit_trails()
		assert(trail_visible)
		print("PASS: short skill glints, filled trails, thin edges and fade in the rendered viewport")
		assert(await _audit_number_edges())
		print("PASS: critical and hero damage numbers stay inside the rendered battlefield edges")
	Audio.quit_cleanly()
