extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
const ChapterLevels := preload("res://shared/chapter_levels.gd")
const SeriesData := preload("res://shared/series_data.gd")
const SeriesProgress := preload("res://shared/series_progress.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[SERIES] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=10
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false)
	b._core.running=true; b._core.intro_wait=0.0
	b._series_trigs=[]
	b._stats["atk"]=0.0
	b._series_register({"trigger":"every_sec","trigger_val":20,"own_key":"atk","own_val":2})
	b._series_tick(19.9)
	_check("每20秒未到不触发", b._stats["atk"]==0.0)
	b._series_tick(0.2)
	_check("每20秒到点+2", is_equal_approx(b._stats["atk"],2.0))
	b._series_trigs=[]
	b._stats["atk"]=0.0
	b._core.hero["hp_max"]=100.0; b._core.hero["hp"]=40.0
	b._series_register({"trigger":"condition","cond":{"hp_below":0.5},"own_key":"atk","own_val":3})
	b._series_tick(0.1)
	_check("低血条件+3", is_equal_approx(b._stats["atk"],3.0))
	b._series_tick(0.1)
	_check("条件只触发一次", is_equal_approx(b._stats["atk"],3.0))
	b._series_trigs=[]; b._stats["atk"]=0.0
	b._series_register({"trigger":"on_kill","trigger_val":30,"own_key":"atk","own_val":2})
	b._series_on_kill(29); _check("29杀不触发", b._stats["atk"]==0.0)
	b._series_on_kill(1); _check("30杀+2", is_equal_approx(b._stats["atk"],2.0))
	b._series_on_kill(30); _check("再30杀+2", is_equal_approx(b._stats["atk"],4.0))
	b._series_trigs=[]; b._stats["atk"]=0.0
	await _audit_paid_trigger()
	b._run_over=true; b._stats["atk"]=0.0; b._series_tick(20.0)
	_check("结算后不触发", b._stats["atk"]==0.0)
	_audit_chapter_rolls()
	_audit_opening_pool()
	_audit_wave_triggers()
	await _audit_series_settlement()
	print("[SERIES] atk=%f" % b._stats["atk"])
	print("PASS: series triggers" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)

func _audit_paid_trigger() -> void:
	const CARD_ID := "ip_cq_t1"
	b._series_trigs.clear()
	# 固定一张真实卡作可复现测试，扣费、选卡、飞入和触发走正常流程。
	b._card_db[CARD_ID] = SeriesData.card_entry(CARD_ID)
	b._pool = [CARD_ID]
	var cost: int = b._draw_cost()
	var balance: int = b._crystal
	b._show_draw(true)
	var choice = b._draw_cards[0]
	_check("付费后出现攻沙号令且只扣一次", b._crystal == balance - cost and choice.data.get("_id") == CARD_ID)
	var art: Texture2D = choice._art_rect.texture
	_check("候选加载触发卡默认卡面", art != null and art.resource_path == SeriesData.TRIGGER_CARD_ART)
	var risk := SeriesData.card_entry("ip_xy_k3")
	_check("风险卡使用不同卡面", risk.get("art") == SeriesData.RISK_CARD_ART and b._draw_art(risk["art"]) != null)
	_check("专属卡面保留", SeriesData.card_entry("ip_xy_hero4").get("art") == SeriesData.card_art("ip_xy_hero4")
		and not SeriesData.card_art("ip_xy_hero4").is_empty())
	if DisplayServer.get_name() != "headless":
		await create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		_check("候选截图写入", root.get_texture().get_image().save_png("res://../draw-card.png") == OK)
	b._on_draw_pick(choice)
	await create_timer(0.65).timeout
	_check("选卡后回到战斗并注册触发", b._acquired.has(CARD_ID) and not b._draw_open and b._series_trigs.size() == 1)
	_check("卡组缩略图与候选一致", b._slots[0].idx == CARD_ID and b._slots[0].art == art)
	b._pick_card(CARD_ID)
	_check("详情卡面与类别", b._detail_art.texture == art and b._detail_combo.text == "触发卡 · R")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		_check("详情截图写入", root.get_texture().get_image().save_png("res://../card-details.png") == OK)
	b._detail_layer.hide()
	if b._series_trigs.size() != 1:
		return
	var base: float = b._stats["atk"]
	b._toast_queue.clear()
	b._toast_busy = true
	b._series_on_kill(29)
	_check("首次触发之前无提示", b._toast_queue.is_empty() and b._stats["atk"] == base)
	b._series_on_kill(31)
	_check("同次多杀两次到账并合成一个首触发提示",
		is_equal_approx(b._stats["atk"], base + 4.0) and b._toast_queue.size() == 1
		and str(b._toast_queue[0]).contains("攻沙号令 · 攻击 +4"))
	var floats: int = b._core._floats.size()
	b._series_on_kill(30)
	b._series_on_kill(30)
	_check("后续触发继续到账且飘字限频", is_equal_approx(b._stats["atk"], base + 8.0)
		and b._toast_queue.size() == 1 and b._core._floats.size() == floats + 1)
	if DisplayServer.get_name() != "headless":
		b._toast_next()
		await RenderingServer.frame_post_draw
		_check("图形窗口显示首触发提示", b._toast_lb.visible and b._toast_lb.text.contains("攻沙号令 · 攻击 +4"))
		_check("首触发截图写入", root.get_texture().get_image().save_png("res://../first-trigger.png") == OK)

func _audit_chapter_rolls() -> void:
	const SID := "ip_xiyou"
	const ROLL_SEED := 20261203
	SeriesProgress.reset()
	SeriesProgress.crack_open = true
	SeriesProgress.unlocked[SID] = true
	SeriesProgress.kills[SID] = 37
	# 彩蛋已集齐，阻止成功后再次随机选奖。固定种子检查每个节点掷骰次数。
	SeriesProgress.hidden[SID] = SeriesData.series(SID)["hidden"].duplicate()
	b._run_over = false
	b._no_ui = true
	b._toast_busy = true
	b._toast_queue.clear()
	seed(ROLL_SEED)
	randf()
	var after_one_roll := randf()
	var after_two_rolls := randf()

	seed(ROLL_SEED)
	b._note_series_kills(22) # 跨局 37 + 本局 22 = 59。
	_check("未到线章阈值不提示", b._toast_queue.is_empty())
	b._note_series_kills(1)
	b._note_series_kills(1)
	_check("59→60→61 只提示及掷骰一次",
		b._toast_queue == ["西游 · 石猴出世 已解锁"] and randf() == after_one_roll)

	b._toast_queue.clear()
	seed(ROLL_SEED)
	b._note_series_kills(120) # 61→181 跨过两个新节点。
	_check("同批跨两章逐章提示及掷骰",
		b._toast_queue == ["西游 · 大闹天宫 已解锁", "西游 · 五行山下 已解锁"]
		and randf() == after_two_rolls)
	_check("线章击杀留到结算累计", SeriesProgress.series_kills(SID) == 37)
	b._flush_series_kills()
	b._flush_series_kills()
	_check("重复结算不重复累加线章击杀",
		SeriesProgress.series_kills(SID) == 181 and SeriesProgress.chapter_count(SID) == 3)

func _audit_opening_pool() -> void:
	const CARD_ID := "ip_cq_t1"
	LS.first_clear = {"9": true}
	LS.max_unlocked = LS.LEVELS.size()
	LS.current_level = 1
	LS.chapter_run = 0
	LS.waves_override = 0
	SeriesProgress.reset()
	SeriesProgress.unlocked["ip_chuanqi"] = true
	var opening = Battle.instantiate()
	opening.prepare_entry_art()
	root.add_child(opening)
	_check("裂缝已开时重玩首关仍只进基础成长卡",
		SeriesProgress.crack_open and SeriesProgress.unlocked_cards("ip_chuanqi").has(CARD_ID)
		and not opening._pool.is_empty()
		and opening._pool.all(func(id) -> bool: return LS.card_allowed(str(id))))
	var balance: int = opening._crystal
	var cost: int = opening._draw_cost()
	opening._show_draw(true)
	_check("重玩首关正常付费首抽仍给基础成长卡",
		opening._crystal == balance - cost and not opening._draw_cards.is_empty()
		and opening._draw_cards.all(func(choice) -> bool: return LS.card_allowed(str(choice.data.get("_id", "")))))
	opening.free()

	ChapterLevels.configure_chapter_run(2, 1)
	var formal = Battle.instantiate()
	formal.prepare_entry_art()
	root.add_child(formal)
	_check("正式章的第一关仍可抽到传奇触发卡",
		LS.chapter_run == 2 and LS.chapter_level == 1 and formal._pool.has(CARD_ID))
	formal.free()

func _audit_wave_triggers() -> void:
	LS.first_clear = {}
	LS.current_level = 6
	LS.chapter_run = 0
	LS.waves_override = 0
	var battle = Battle.instantiate()
	root.add_child(battle)
	battle.set_process(false)
	battle._core.set_process(false)
	battle._curio_id = ""
	var crystal_pct: float = battle._crystal_pct
	for i in 2:
		_advance_test_wave(battle)
	battle._series_register(SeriesData.card_entry("ip_xy_r3"))
	battle._series_tick(0.1)
	_check("第3波购入每波卡时不补发", battle._core.wave == 3 and is_equal_approx(battle._crystal_pct, crystal_pct))
	for i in 3:
		_advance_test_wave(battle)
	battle._series_tick(0.1)
	_check("持卡后首次进入第4至6波各加6%灵晶收益",
		battle._core.wave == 6 and is_equal_approx(battle._crystal_pct, crystal_pct + 18.0))

	var crystal: int = battle._crystal
	battle._backwash()
	_check("回潮6→1当下不给每波收益",
		battle._core.wave == 1 and is_equal_approx(battle._crystal_pct, crystal_pct + 18.0))
	battle._series_register(SeriesData.card_entry("ip_xy_r1"))
	for i in 5:
		_advance_test_wave(battle)
		battle._series_tick(0.1)
	_check("回潮重开第2至6波时旧卡、新卡均无重复收益",
		battle._core.wave == 6 and is_equal_approx(battle._crystal_pct, crystal_pct + 18.0) and battle._crystal == crystal)
	battle._core._wave_spawned = battle._core._wave_quota
	battle._show_exit(true)
	battle._process(battle._wave_interval())
	_check("暂停窗口内未开新波且不发每波收益",
		battle._core.wave == 6 and is_equal_approx(battle._crystal_pct, crystal_pct + 18.0) and battle._crystal == crystal)
	battle._show_exit(false)
	_advance_test_wave(battle)
	battle._series_tick(0.1)
	_check("首开第7波旧卡、新卡各生效一次",
		battle._core.wave == 7 and is_equal_approx(battle._crystal_pct, crystal_pct + 24.0) and battle._crystal == crystal + 1)

	battle._life = 1
	battle._on_hero_down()
	battle._schedule_tick(99.0)
	battle._series_tick(99.0)
	_check("倒地命尽和结算后均不再发每波收益",
		battle._run_over and is_equal_approx(battle._crystal_pct, crystal_pct + 24.0) and battle._crystal == crystal + 1)
	battle.free()

func _advance_test_wave(battle) -> void:
	battle._core._wave_spawned = battle._core._wave_quota
	battle._schedule_tick(battle._wave_interval())

func _audit_series_settlement() -> void:
	const SID := "ip_xiyou"
	var egg_seed := 0
	while egg_seed < 1000:
		seed(egg_seed)
		if randf() < 0.03:
			break
		egg_seed += 1
	_check("彩蛋命中种子存在", egg_seed < 1000)
	LS.first_clear["9"] = true
	LS.first_clear["6"] = false
	LS.chapter_run = 1
	LS.current_level = 6
	SeriesProgress.reset()
	SeriesProgress.unlocked[SID] = true
	SeriesProgress.seen[SID] = true
	SeriesProgress.crack_shown = true
	SeriesProgress.kills[SID] = 538
	SeriesProgress.fails[SID] = 2
	_check("写入旧线章进度", SeriesProgress.save() == OK)
	for earned in [1, 2]:
		var replay = await _settlement_battle()
		var attack: float = replay._stats["atk"]
		seed(egg_seed)
		replay._note_series_kills(earned)
		_check("本局击杀暂存，跨阈值时彩蛋已在局内生效",
			SeriesProgress.series_kills(SID) == 538 and not SeriesProgress.is_finished(SID)
			and SeriesProgress.hidden.get(SID, []).is_empty()
			and replay._series_eggs_run.has(SID) == (earned == 2)
			and (float(replay._stats["atk"]) > attack) == (earned == 2))
		replay._quit()
		await scene_changed
		var cfg := ConfigFile.new()
		_check("弃局后击杀、终极、彩蛋和败退次数同时不变",
			cfg.load(SeriesProgress.SAVE_PATH) == OK and cfg.get_value("series", "kills", {}).get(SID) == 538
			and not cfg.get_value("series", "finished", {}).get(SID, false)
			and cfg.get_value("series", "hidden", {}).get(SID, []).is_empty()
			and cfg.get_value("series", "fails", {}).get(SID) == 2)

	var battle = await _settlement_battle()
	seed(egg_seed)
	battle._note_series_kills(2)
	var tmp := ProjectSettings.globalize_path(SeriesProgress.SAVE_PATH + ".tmp")
	_check("注入隔离存档写入失败", DirAccess.make_dir_absolute(tmp) == OK)
	battle._end_run(true)
	battle._leave_result(false)
	_check("保存失败时保留结算与待保存内容",
		current_scene == battle and battle._result_save_pending and battle._series_kills_run.get(SID) == 2
		and SeriesProgress.series_kills(SID) == 538 and not SeriesProgress.is_finished(SID)
		and not bool(LS.first_clear.get("6", false)))
	_check("恢复隔离存档写入", DirAccess.remove_absolute(tmp) == OK)
	_check("恢复后可保存，重复结算仍只记一份", battle._try_save_result_before_exit() and battle._try_save_result_before_exit())
	var saved := ConfigFile.new()
	_check("击杀、终极、彩蛋同一份磁盘快照",
		saved.load(SeriesProgress.SAVE_PATH) == OK and saved.get_value("series", "kills", {}).get(SID) == 540
		and bool(saved.get_value("series", "finished", {}).get(SID, false))
		and saved.get_value("series", "hidden", {}).get(SID, []).size() == 1
		and bool(LS.first_clear.get("6", false)))
	battle._leave_result(false)
	await scene_changed

	const OTHER := "ip_chuanqi"
	SeriesProgress.unlocked[OTHER] = true
	SeriesProgress.seen[OTHER] = true
	SeriesProgress.fails[OTHER] = 2
	var kills_before_defeat := SeriesProgress.series_kills(OTHER)
	battle = await _settlement_battle()
	battle._note_series_kills(1)
	battle._end_run(false)
	_check("败退保存击杀和第三次失败，重复保存不再计次",
		battle._try_save_result_before_exit() and SeriesProgress.is_dark(OTHER)
		and SeriesProgress.fails.get(OTHER) == 3 and SeriesProgress.series_kills(OTHER) == kills_before_defeat + 1)

func _settlement_battle():
	change_scene_to_packed(Battle)
	await scene_changed
	var battle = current_scene
	battle.set_process(false)
	battle._core.set_process(false)
	battle._no_ui = true
	return battle

func _check(n:String,ok:bool):
	print(("[SERIES] PASS " if ok else "[SERIES] FAIL ")+n); if not ok: fails.append(n)
