extends SceneTree
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const Audio := preload("res://shared/audio.gd")

func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").ends_with("wuxia-regression"):
		quit(2)
		return
	call_deferred("_run")

func _battle():
	LS.ensure_loaded()
	LS.current_level = 6
	var b = Battle.instantiate()
	root.add_child(b)
	b.set_process(false)
	b._core.set_process(false)
	return b

func _quest(b, id: String) -> Dictionary:
	for q in b.QUEST_POOL:
		if q["id"] == id: return b._q_prepare(q)
	return {}

func _button(node: Node, label: String) -> Button:
	if node is Button and node.text == label: return node
	for child in node.get_children():
		var found := _button(child, label)
		if found != null: return found
	return null

func _click(control: Control) -> void:
	var point := control.get_global_transform() * (control.size * 0.5)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		root.push_input(event, true)

func _audit_first_offer_graphics() -> void:
	for accept in [false, true]:
		LS.current_level = 4
		var b = Battle.instantiate()
		root.add_child(b)
		b.set_process(false)
		b._core.set_process(false)
		await create_timer(0.58).timeout
		b._tut.cancel()
		b._tutorial_pause(false)
		b.set_process(false)
		b._core.set_process(false)
		b._q_offer = _quest(b, "qdf")
		b._q_refresh()
		assert(b._q_pop == null and b._q_cur.is_empty() and b._q_orb.visible)
		_click(b._q_orb)
		assert(b._q_pop != null)
		await create_timer(0.38).timeout
		var pick := _button(b._q_pop, "接 受" if accept else "放 弃")
		assert(pick != null)
		_click(pick)
		assert(b._q_pop == null and not b._q_orb.visible)
		if accept:
			assert(b._q_cur.get("id", "") == "qdf")
			var required_waves: int = b._q_cur["need"]
			b._qc("clearwave", required_waves)
			assert(b._q_done == 1 and b._q_cur.is_empty())
		else:
			assert(b._q_giveup == 1 and b._q_cur.is_empty())
		assert(not b._q_orb.visible)
		b.queue_free()
		await process_frame
	print("PASS: encounter offer stays optional, real graphical clicks can accept or decline")

func _run() -> void:
	# 存活时正常献祭不致死；完成后清除正在查看的旧详情。
	var b = _battle()
	var c = b._core
	c.hero["hp"] = 100.0
	b._q_offer = _quest(b, "xj")
	b._q_open_popup()
	_button(b._q_pop, "接 受").pressed.emit()
	assert(c.hero["hp"] == 80.0 and b._q_cur["id"] == "xj" and b._q_pop == null)
	b._q_open_popup()
	var crystal: int = b._crystal
	b._q_tick(60.0)
	assert(b._q_done == 1 and b._crystal == crystal + 130 and b._q_pop == null)
	b._q_finish("done")
	assert(b._crystal == crystal + 130)
	c.hero["hp"] = 0.5
	b._q_activate(_quest(b, "xj"))
	assert(c.hero["hp"] == 0.5) # 扣血不会使存活角色死亡，也不反向治疗。
	b.queue_free()
	await process_frame
	# 旧按钮在弹窗关闭/替换后不能接取或放弃新奇遇。
	b = _battle()
	b._q_offer = _quest(b, "xj")
	b._q_open_popup()
	var old_accept := _button(b._q_pop, "接 受")
	var old_decline := _button(b._q_pop, "放 弃")
	b._q_close_popup()
	b._q_offer = _quest(b, "dj")
	b._q_open_popup()
	var current: Control = b._q_pop
	old_accept.pressed.emit()
	old_decline.pressed.emit()
	assert(b._q_offer["id"] == "dj" and b._q_cur.is_empty() and b._q_pop == current and b._q_giveup == 0)
	_button(current, "放 弃").pressed.emit()
	assert(b._q_offer.is_empty() and b._q_giveup == 1 and b._q_pop == null)
	b.queue_free()
	await process_frame
	# 末波开场保留到期的空槽，空档恢复后只发一次。首领登场后不再发新奇遇。
	b = _battle()
	c = b._core
	c.set_wave(b._max_wave)
	b._q_t = b._q_interval()
	b._wave_clock = 2.0
	b._q_tick(0.0)
	assert(b._q_offer.is_empty() and b._q_seen == 0)
	b._wave_clock = 5.0
	b._q_tick(0.0)
	assert(not b._q_offer.is_empty() and b._q_seen == 1)
	b._q_decline()
	c.boss_alive = true
	b._boss_spawned = true
	b._q_t = b._q_interval()
	b._q_tick(1.0)
	assert(b._q_offer.is_empty() and b._q_seen == 1)
	# 已接任务仍在首领战中计时和结算。
	b._q_activate(_quest(b, "xj"))
	b._q_tick(60.0)
	assert(b._q_done == 1)
	b._q_t = b._q_interval()
	c.boss_alive = false
	b._q_tick(0.0)
	assert(b._q_offer.is_empty() and b._q_seen == 1)
	# 回潮撤销首领状态并回到前一波时，可以重新收到已到期的机会。
	b._boss_spawned = false
	c.set_wave(b._max_wave - 1)
	b._q_tick(0.0)
	assert(not b._q_offer.is_empty() and b._q_seen == 2)
	b.queue_free()
	await process_frame
	# 死亡/核心停止/结算后，各入口不复活、不扣款、不发奖、不继续倒计时。
	for mode in ["dead", "stopped", "result"]:
		b = _battle()
		c = b._core
		b._wen = 1000
		b._q_offer = _quest(b, "xj")
		b._q_open_popup()
		if mode == "dead": c.hero["hp"] = 0.0
		elif mode == "stopped": c.running = false
		else: b._end_run(false)
		var hp: float = c.hero["hp"]
		b._q_accept()
		b._q_decline()
		b._q_activate(_quest(b, "xj"))
		assert(c.hero["hp"] == hp and b._q_cur.is_empty() and b._q_offer["id"] == "xj" and b._q_giveup == 0)
		b._q_offer = {}
		b._q_roll()
		b._q_open_popup()
		assert(b._q_offer.is_empty())
		b._q_cur = _quest(b, "xj")
		b._q_cur["t"] = 1.0
		crystal = b._crystal
		b._q_tick(2.0)
		b._q_finish("done")
		assert(b._q_cur["t"] == 1.0 and b._q_done == 0 and b._crystal == crystal)
		b._q_cur = _quest(b, "dj")
		b._q_instant(b._q_cur)
		assert(b._wen == 1000 and b._q_done == 0 and b._q_fail == 0)
		if mode == "result": assert(b._q_pop == null)
		b.queue_free()
		await process_frame
	# 真实倒地会清掉任务目标并推进下一波，剩余目标不能被算作击杀。
	for id in ["pz", "zd", "dt", "sy", "yx", "xj"]:
		b = _battle()
		c = b._core
		b._life = 100
		c.set_wave(3)
		b._q_activate(_quest(b, id))
		assert(not b._q_cur.is_empty())
		crystal = b._crystal
		c.hero["hp"] = 0.0
		c.running = false
		b._on_hero_down()
		b._q_tick(0.0)
		assert(b._q_cur.is_empty() and b._q_fail == 1 and b._q_done == 0 and b._crystal == crystal,
			"A hero defeat must fail encounter %s without rewards" % id)
		assert(c.zone.is_empty() and c.champion == 0)
		b.queue_free()
		await process_frame
	print("PASS: encounter actions, reward boundaries, and interruption on actual hero defeat")
	if DisplayServer.get_name() != "headless":
		await _audit_first_offer_graphics()
	Audio.quit_cleanly()
