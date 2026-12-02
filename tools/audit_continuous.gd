extends SceneTree
const Iso := preload("res://tools/test_isolation.gd")
const BATTLE := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const GS := preload("res://shared/game_state.gd")

var b = null
var fails: Array[String] = []

func _initialize() -> void:
	var e := Iso.verify()
	if e != "":
		print("[CONT] REJECT " + e); quit(2); return
	seed(20261116)
	LS.ensure_loaded(); LS.current_level = 6; LS.max_unlocked = 10
	GS.ensure_loaded()
	b = BATTLE.instantiate(); root.add_child(b)

func _process(_dt: float) -> bool:
	if b == null or b._core == null or not b.is_inside_tree():
		return true
	if not b.is_inside_tree():
		return true
	b._tut.cancel(); b._tut.queue_free(); b.set("_tut", null); b.set("_tutorial_pause", Callable())
	var core = b._core
	core.intro_wait = 0.0
	core.running = true
	b._run_over = false
	# A. 未排定完不换波
	core.foes.clear(); core.set_wave(3); core.wave_reset_quota()
	core._wave_spawned = core._wave_quota - 1
	b._wave_clock = 99.0
	b._schedule_tick(0.0)
	_check("定额未排定完不换波", int(core.wave) == 3)
	core._wave_spawned = core._wave_quota
	b._wave_clock = 99.0
	b._schedule_tick(0.0)
	_check("排定完到点换波", int(core.wave) == 4 and bool(b._wave_issued.get(3, false)))
	# B. 清波奖励一次
	core.foes.clear()
	core._wave_spawned = core._wave_quota
	b._rewarded_waves.erase(4)
	var wen0: int = b._wen
	b._wave_issued.erase(4)
	b._schedule_tick(0.0)
	_check("清波记一次", bool(b._rewarded_waves.get(4, false)))
	var wen1: int = b._wen
	_check("清波给钱", wen1 > wen0)
	b._schedule_tick(0.0)
	_check("清波不重复给钱", b._wen == wen1)
	# B2. 普通波已经投放完，新增定额后须等同波新怪一起清掉。
	const extended_wave := 2
	core.set_wave(extended_wave); core.wave_reset_quota()
	var original: Dictionary = core._spawn_foe("normal", 1.0, 1.0)
	core._wave_spawned = core._wave_quota
	b._schedule_tick(0.0)
	_check("普通波定额投放完且仍有存活目标", b._wave_issued.has(extended_wave) and core.wave_alive(extended_wave) == 1)
	b._wave_extra += 1
	b._push_run_mods()
	core._kill_foe(original)
	var before_extension_clear: int = b._wen
	b._schedule_tick(0.0)
	_check("普通波空场但新增定额未出时不发清波奖", not core.wave_spawn_complete()
		and not b._wave_settled.has(extended_wave) and b._wen == before_extension_clear)
	core._tick_wave_spawn(1.0)
	b._schedule_tick(0.0)
	_check("新增普通怪在场时不发清波奖", core.wave_spawn_complete()
		and core.wave_alive(extended_wave) == 1 and not b._rewarded_waves.has(extended_wave))
	var extension: Dictionary = core.foes.back()
	b._wave_clock = 99.0
	b._schedule_tick(0.0)
	_check("追加定额投放完可换波并保留旧怪", int(core.wave) == extended_wave + 1
		and not core.wave_spawn_complete() and core.wave_alive(extended_wave) == 1)
	core._kill_foe(extension)
	b._schedule_tick(0.0)
	_check("击败新增普通怪后才发清波奖", b._rewarded_waves.has(extended_wave))
	b._wave_extra -= 1
	b._push_run_mods()
	# C. 回潮撤怪不发清波奖
	core.set_wave(5); core.wave_reset_quota()
	var f = core._spawn_foe("normal", 1.0, 1.0)
	core._wave_spawned = core._wave_quota
	b._wave_issued.erase(5); b._rewarded_waves.erase(5)
	b._schedule_tick(0.0)
	var kills0: int = int(b._kills)
	b._backwash()
	_check("撤怪不计击杀", int(b._kills) == kills0)
	_check("回潮标记撤怪波次", bool(b._withdrawn_waves.get(5, false)))
	_check("撤怪不发清波奖", not bool(b._rewarded_waves.get(5, false)))
	# 重刷同一波时，旧批次的撤场状态不得吞掉真实清波奖。
	core.set_wave(5); core.wave_reset_quota()
	var replayed: Dictionary = core._spawn_foe("normal", 1.0, 1.0)
	core._wave_spawned = core._wave_quota
	b._schedule_tick(0.0)
	_check("重刷第五波投放后仍等新怪击败", not b._rewarded_waves.has(5) and core.wave_alive(5) == 1)
	core._kill_foe(replayed)
	var wen_after_replay_kill: int = b._wen
	b._schedule_tick(0.0)
	_check("重刷后真实清波可领原先未领的奖励", b._rewarded_waves.has(5) and b._wen > wen_after_replay_kill)
	var wen_after_replay_clear: int = b._wen
	b._schedule_tick(0.0)
	_check("重刷波清波奖只发一次", b._wen == wen_after_replay_clear)
	core.set_wave(4); core.wave_reset_quota()
	core._wave_spawned = core._wave_quota
	b._schedule_tick(0.0)
	_check("回潮前已清过的波不会再领清波奖", b._wen == wen_after_replay_clear)
	# C2. 倒地后跳波时，留场的旧怪和当波怪都被撤下。
	core.foes.clear()
	core.set_wave(6); core.wave_reset_quota()
	core._spawn_foe("normal", 1.0, 1.0)
	core._wave_spawned = core._wave_quota
	b._wave_issued.erase(6); b._rewarded_waves.erase(6)
	b._schedule_tick(0.0)
	_check("旧波已排定且怪物留场", b._wave_issued.has(6) and core.wave_alive(6) == 1)
	core.set_wave(7); core.wave_reset_quota()
	core._spawn_foe("normal", 1.0, 1.0)
	b._wave_clock = 12.0
	b._life = 100
	b._on_hero_down()
	_check("倒地后进下一波并重新计时", not b._run_over and int(core.wave) == 8 and b._wave_clock == 0.0)
	_check("倒地撤下旧波和当波的怪", b._withdrawn_waves.has(6) and b._withdrawn_waves.has(7))
	var wen_after_down: int = b._wen
	b._schedule_tick(0.0)
	_check("死亡清场不补发旧波奖", not b._rewarded_waves.has(6) and b._wen == wen_after_down)
	# D. 末波首领 ≤6
	var wmax := int(b._max_wave)
	core.foes.clear()
	core.foe_mul = 20.0 # 确保本用例命中随攻击计算的气血安全阀。
	b._begin_scheduled_wave(wmax)
	var entry_attack := float(core.attr_final("atk"))
	_check("末波进场时锁定首领气血参考", is_equal_approx(b._boss_hp_reference_attack, entry_attack))
	b._apply_flat_growth(20.0, 0.0)
	core._wave_spawned = core._wave_quota
	core.boss_required = true
	core.boss_alive = false; core.boss_spawned_once = false
	b._boss_spawned = false
	for i in 7:
		var f2 = core._spawn_foe("normal", 1.0, 1.0)
		f2["wave_tag"] = wmax
	b._schedule_tick(0.0)
	_check("末波 7 杂兵不出首领", not bool(b._boss_spawned))
	var killed := 0
	for f3 in core.foes:
		if killed < 1 and int((f3 as Dictionary).get("wave_tag", -1)) == wmax and not bool((f3 as Dictionary).get("boss", false)):
			(f3 as Dictionary)["hp"] = 0.0
			killed += 1
	b._schedule_tick(0.0)
	_check("末波 ≤6 杂兵出首领", bool(b._boss_spawned) and bool(core.boss_alive))
	var first_boss: Dictionary = core._boss_foe(false)
	_check("末波攻击成长生效且首领气血不跟涨", is_equal_approx(core.attr_final("atk"), entry_attack + 20.0)
		and is_equal_approx(float(first_boss.get("hp_max", 0.0)), entry_attack * 1.6 * 25.0))
	# D2. 杂兵同时清完，调度同一帧才生成首领。
	core.foes.clear()
	core.boss_alive = false; core.boss_spawned_once = false
	b._boss_spawned = false
	b._apply_flat_growth(-30.0, 0.0)
	b._schedule_tick(0.0)
	_check("末波杂兵先清完仍等首领", core.boss_alive and not b._rewarded_waves.has(wmax) and not b._run_over)
	var weaker_boss: Dictionary = core._boss_foe(false)
	_check("末波攻击降低时仍适用当前安全阀", is_equal_approx(float(weaker_boss.get("hp_max", 0.0)),
		float(core.attr_final("atk")) * 1.6 * 25.0))
	# 首领已经登场后拿到增怪效果，新增的末波定额也必须实际投放。
	b._wave_extra += 1
	b._push_run_mods()
	var boss: Dictionary = core._boss_foe(false)
	boss["hp"] = 0.0
	core._kill_foe(boss)
	_check("首领经核心正常击败", not core.boss_alive and bool(boss.get("_death_settled", false)))
	b._schedule_tick(0.0)
	_check("首领击败后仍等待新增末波定额投放",
		not core.wave_spawn_complete() and not b._run_cleared and not b._rewarded_waves.has(wmax))
	core._tick_wave_spawn(1.0)
	b._schedule_tick(0.0)
	_check("新增末波怪投放后仍等待击败", core.wave_spawn_complete() and core.wave_alive(wmax) == 1 and not b._run_cleared)
	if not core.foes.is_empty():
		core._kill_foe(core.foes.back())
	b._schedule_tick(0.0)
	_check("击败首领与新增末波怪后结算", b._run_cleared and b._rewarded_waves.has(wmax))
	for s in fails: print("[CONT] FAIL " + s)
	print("PASS: continuous advance, settle-once, withdrawal and boss threshold" if fails.is_empty() else ("FAIL: " + str(fails)))
	quit(0 if fails.is_empty() else 1)
	return false

func _check(name: String, ok: bool) -> void:
	print(("[CONT] PASS " if ok else "[CONT] FAIL ") + name)
	if not ok: fails.append(name)
