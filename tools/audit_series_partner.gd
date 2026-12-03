extends SceneTree

const Battle := preload("res://kushou/battle_ui.tscn")
const Isolation := preload("res://tools/test_isolation.gd")
const LevelStateData := preload("res://shared/level_state.gd")
const Chapters := preload("res://shared/chapter_levels.gd")
const Series := preload("res://shared/series_progress.gd")
const PARTNER := "ip_bk_hero2"
const SERIES_ID := "ip_baokemeng"

var failures: Array[String] = []

func _initialize() -> void:
	var error := Isolation.verify()
	if not error.is_empty():
		push_error(error)
		quit(2)
		return
	call_deferred("_run")

func _run() -> void:
	seed(20261203)
	LevelStateData.ensure_loaded()
	LevelStateData.first_clear["9"] = true
	Series.reset()
	_check("未激活时起手不入池", not Series.unlocked_cards(SERIES_ID).has(PARTNER))
	Series.crack_open = LevelStateData.crack_available()
	Series.mark_crack_shown()
	Series.ensure_first_line()
	_check("正常章节入口激活精灵线", Series.unlock_for_chapter(12) == SERIES_ID)
	_check("起手入池，冠军 EX 仍要求通线",
		Series.unlocked_cards(SERIES_ID).has(PARTNER) and not Series.unlocked_cards(SERIES_ID).has("ip_bk_end"))
	Series.mark_seen("ip_chuanqi")
	Series.mark_seen(SERIES_ID)
	var battle = _start_battle()
	if await _buy_partner(battle):
		await _audit_natural(battle)
	battle.free()
	battle = _start_battle()
	if await _buy_partner(battle):
		await _audit_bandit(battle)
	battle.free()
	print("PASS: series partner" if failures.is_empty() else "FAIL: " + str(failures))
	quit(0 if failures.is_empty() else 1)

func _start_battle():
	seed(20261203)
	Chapters.configure_chapter_run(12, 1)
	var battle = Battle.instantiate()
	root.add_child(battle)
	battle.set_process(false)
	battle._core.set_process(false)
	battle._core.running = true
	battle._core.intro_wait = 0.0
	battle._begin_scheduled_wave(2)
	battle._refresh_wave_hud(2)
	return battle

func _buy_partner(battle) -> bool:
	_check("正式章完整卡池包含起手", battle._pool.has(PARTNER) and battle._pool.size() > 3)
	battle._crystal = 400
	var attack_before: float = battle._stats["atk"]
	var draw_cost: int = battle._draw_cost()
	battle._show_draw(true)
	_check("付费确实扣灵晶", battle._crystal == 400 - draw_cost)
	var choice = _candidate(battle)
	var rerolls := 0
	while choice == null and rerolls < 60:
		battle._on_refresh()
		await create_timer(0.28).timeout
		choice = _candidate(battle)
		rerolls += 1
	_check("完整卡池通过付费抽卡及刷新取得伙伴候选", choice != null)
	if choice == null:
		return false
	if DisplayServer.get_name() != "headless":
		await create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../partner-draw.png")
	battle._on_draw_pick(choice)
	await create_timer(0.68).timeout
	_check("正常入组只占一格且只加一次攻击",
		battle._cards == [PARTNER] and battle._partner_stage == 1
		and is_equal_approx(float(battle._stats["atk"]), attack_before + 6.0))
	_check("入手后准备与下一次普攻协战", battle._partner_attack_pending)
	print("[PARTNER] received wave=%d rerolls=%d pool=%d" % [battle._core.wave, rerolls, battle._pool.size()])
	return battle._cards.has(PARTNER)

func _candidate(battle):
	for card in battle._draw_cards:
		if str(card.data.get("_id", "")) == PARTNER:
			return card
	return null

func _audit_natural(battle) -> void:
	var start_atk: float = battle._stats["atk"]
	await _observe_strike(battle, 1, "starter")
	battle._begin_scheduled_wave(2)
	_check("同波回调不重新安排协战", not battle._partner_attack_pending and battle._partner_later_waves == 0)
	battle._begin_scheduled_wave(3)
	_check("首个后续波计数一次", battle._partner_later_waves == 1 and battle._partner_stage == 1)
	for cid in battle._pool:
		if battle._cards.size() == 10:
			break
		if not battle._cards.has(cid):
			battle._cards.append(cid)
	battle._begin_scheduled_wave(4)
	_check("满十格仍能在原格进化", battle._cards.size() == 10 and battle._cards[0] == PARTNER
		and battle._partner_stage == 2 and battle._slots[0].card_name == "雷丘")
	await _observe_strike(battle, 2, "evolved")
	battle._backwash()
	battle._begin_scheduled_wave(4)
	_check("回潮重开旧波不进化也不重复协战", battle._partner_later_waves == 2 and not battle._partner_attack_pending)
	if DisplayServer.get_name() != "headless":
		await create_timer(0.75).timeout
	battle._begin_scheduled_wave(5)
	battle._begin_scheduled_wave(6)
	_check("再经历两自然波成为冠军搭档，且不重复加面板", battle._partner_stage == 3
		and battle._cards.size() == 10 and is_equal_approx(start_atk, float(battle._stats["atk"])))
	await _observe_strike(battle, 3, "champion")
	battle._cards = [PARTNER]
	battle._devour_random()
	battle._begin_scheduled_wave(7)
	_check("真实吞噬后保留攻击，停止继续成长和协战", battle._cards.is_empty()
		and is_equal_approx(start_atk, float(battle._stats["atk"])) and not battle._partner_attack_pending
		and battle._partner_later_waves == 4)

func _audit_bandit(battle) -> void:
	battle._begin_scheduled_wave(3)
	battle._begin_scheduled_wave(4)
	battle._begin_scheduled_wave(5)
	_check("第5波仍待终进阶", battle._partner_stage == 2 and battle._partner_later_waves == 3)
	battle._chal_press(4)
	for foe: Dictionary in battle._core.foes:
		if int(foe.get("chal", -1)) != 4:
			continue
		var before: int = battle._wen
		battle._core.reflect_damage(foe, float(foe["hp"]) * 2.0)
		_check("真实匪首结算提前完成，仍正常发挑战文钱", bool(foe.get("_death_settled", false))
			and battle._partner_stage == 3 and battle._partner_later_waves == 3 and battle._wen > before)
		await _observe_strike(battle, 3, "bandit")
		return
	_check("通过正常挑战入口登场匪首", false)

func _observe_strike(battle, expected: int, screenshot: String) -> void:
	battle._core.foes.clear()
	battle._core.spawn_challenge(0, 4, false)
	var targets: Array = battle._core.foes
	for index in targets.size():
		var foe: Dictionary = targets[index]
		foe["x"] = battle._core.hero_pos.x + (index - 1) * 35.0
		foe["y"] = battle._core.hero_pos.y - 55.0
		foe["hp"] = 10000.0
		foe["hp_max"] = 10000.0
	if targets.size() < expected or targets.size() < 2:
		_check("脚本准备真实战斗目标", false)
		return
	if DisplayServer.get_name() != "headless":
		battle._process(0.0)
		battle._core.set_process(false)
	battle._core._hero_strike(targets[0], true)
	_check("手动普攻不触发多目标协战", battle._partner_attack_pending)
	targets[0]["hp"] = 10000.0
	battle._core._hero_strike(targets[0])
	var hit_count := 0
	for foe: Dictionary in targets:
		if float(foe["hp"]) < 10000.0:
			hit_count += 1
	_check("%s 自动命中后实际攻击 %d 个目标" % [screenshot, expected],
		hit_count == expected and not battle._partner_attack_pending)
	if DisplayServer.get_name() != "headless":
		await create_timer(0.07).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../partner-" + screenshot + "-strike.png")
	var second_hp: float = targets[1]["hp"]
	battle._core._hero_strike(targets[0])
	_check("%s 同波第二刀不再次协战" % screenshot, targets[1]["hp"] == second_hp)
	if DisplayServer.get_name() != "headless":
		battle._toast_lb.hide()
		battle._pick_card(PARTNER)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../partner-" + screenshot + ".png")
		battle._detail_layer.hide()

func _check(label: String, success: bool) -> void:
	print(("[PARTNER] PASS " if success else "[PARTNER] FAIL ") + label)
	if not success:
		failures.append(label)
