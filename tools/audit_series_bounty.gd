extends SceneTree

const Isolation := preload("res://tools/test_isolation.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LevelState := preload("res://shared/level_state.gd")
const Chapters := preload("res://shared/chapter_levels.gd")
const Progress := preload("res://shared/series_progress.gd")
const CARD := "ip_cq_c1"

var _failed := false

func _initialize() -> void:
	var error := Isolation.verify()
	if not error.is_empty():
		print("[BOUNTY] REJECT ", error)
		quit(2)
		return
	call_deferred("_run")

func _run() -> void:
	LevelState.ensure_loaded()
	LevelState.first_clear = {"9": true}
	Progress.reset()
	Chapters.configure_chapter_run(4, 1)
	var sid := Progress.unlock_for_chapter(4)
	Progress.add_kills(sid, 60)
	Progress.crack_shown = true
	Progress.seen[sid] = true
	await _check_route(0, 24, "safe")
	await _check_route(4, 60, "hard")
	print("FAIL: legend bounty" if _failed else "PASS: legend bounty")
	quit(1 if _failed else 0)

func _check_route(challenge: int, reward: int, label: String) -> void:
	var battle = Battle.instantiate()
	root.add_child(battle)
	battle.set_process(false)
	battle._core.set_process(false)
	battle._core.running = true
	battle._core.intro_wait = 0.0
	_check(label + " 行会令自然入池", battle._pool.has(CARD))
	battle._crystal = 100
	seed(116)
	var cost: int = battle._draw_cost()
	var balance: int = battle._crystal
	battle._show_draw(true)
	var choice = null
	var refreshes := 0
	for attempt in 9:
		for candidate in battle._draw_cards:
			if candidate.data.get("_id") == CARD:
				choice = candidate
				break
		if choice != null or attempt == 8:
			break
		battle._on_refresh()
		refreshes += 1
		await create_timer(0.23).timeout
	_check(label + " 实际扣费抽到行会令", choice != null and battle._crystal == balance - cost - refreshes * 5)
	if choice == null:
		battle.queue_free()
		await process_frame
		return
	battle._on_draw_pick(choice)
	await create_timer(0.65).timeout
	_check(label + " 入组占一格并加攻击", battle._cards == [CARD] and is_equal_approx(battle._stats["atk"], 3.0))

	var normal: Dictionary = battle._core._spawn_foe("normal")
	battle._legend_bounty_tick()
	_check(label + " 标记当前波活怪", is_same(battle._legend_bounty_target, normal))
	if DisplayServer.get_name() != "headless" and challenge == 0:
		battle._process(0.0)
		battle._core.set_process(false)
		await RenderingServer.frame_post_draw
		_check("显示赏金标记", battle._legend_bounty_label.visible)
		_check("保存赏金标记截图", root.get_texture().get_image().save_png("res://../bounty-target.png") == OK)
	var wen: int = battle._wen
	battle._core._kill_foe(normal)
	_check(label + " 真实死亡首次收赏", battle._legend_bounty_paid == 1 and battle._wen >= wen + 18
		and battle._legend_bounty_target.is_empty() and not battle._legend_offer_open())

	for i in (4 if challenge == 4 else 1):
		battle._core._wave_spawned = battle._core._wave_quota
		battle._schedule_tick(battle._wave_interval())
	_check(label + " 新波开放挑战赏金", battle._legend_offer_open())
	battle._toggle_challenge()
	if DisplayServer.get_name() != "headless" and challenge == 4:
		battle._refresh_wave_hud(battle._core.wave)
		await create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		_check("保存挑战选择截图", root.get_texture().get_image().save_png("res://../bounty-choice.png") == OK)
	battle._chal_press(challenge)
	var target: Dictionary = battle._legend_bounty_target
	_check(label + " 手动挑战绑定正确怪与金额", not target.is_empty() and int(target.get("chal", -1)) == challenge
		and battle._legend_bounty_reward == reward and not battle._legend_offer_open())
	var free: int = battle._draw_free
	wen = battle._wen
	battle._core._kill_foe(target)
	_check(label + " 结清第二笔赏金与免费刷新", battle._legend_bounty_paid == 2
		and battle._wen >= wen + reward and battle._draw_free == free + 1)
	wen = battle._wen
	battle._core._kill_foe(target)
	_check(label + " 重复死亡无额外收益", battle._wen == wen and battle._draw_free == free + 1)
	battle._core._wave_spawned = battle._core._wave_quota
	battle._schedule_tick(battle._wave_interval())
	_check(label + " 新波不重开已结清的赏金", battle._legend_bounty_paid == 2
		and battle._draw_free == free + 1 and not battle._legend_offer_open())
	battle.queue_free()
	await process_frame

func _check(label: String, passed: bool) -> void:
	print("[BOUNTY] ", "PASS " if passed else "FAIL ", label)
	if not passed:
		_failed = true
