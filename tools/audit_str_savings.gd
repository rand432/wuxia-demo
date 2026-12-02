extends SceneTree
const Iso := preload("res://tools/test_isolation.gd")
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
var fails: Array[String] = []

func _initialize() -> void:
	var e := Iso.verify()
	if e != "":
		print("[SAVE] REJECT " + e); quit(2); return
	seed(20261116)
	LS.ensure_loaded(); LS.current_level = 6
	call_deferred("_run")

func _new_battle():
	var b = Battle.instantiate()
	root.add_child(b)
	await process_frame
	b._tut.cancel(); b._tut.queue_free(); b.set("_tut", null)
	b.set_process(false)
	b._core.set_process(false)
	b._str_tile.visible = true
	return b

func _run() -> void:
	var b = await _new_battle()
	# 部分资金
	b._str_lv = 5
	b._wen = b._str_batch_cost() - 1
	b._refresh_str_tile()
	_check("差 1 文显示还差", b._str_tile.sub.contains("差1") and not b._str_tile.hot)
	_check("不足时不显示批升钮", b._str_batch_btn == null or not b._str_batch_btn.visible)
	# 敌人继续进场时，末波允许玩家从底栏看出已有的单升选项。
	b._wen = b._str_cost()
	b._core.set_wave(b._max_wave)
	b._refresh_wave_hud(b._max_wave)
	_check("首领前提示可单升", b._str_tile.sub.contains("可升1级") and b._str_tile.hot)
	var single_cost: int = b._str_cost()
	var prep_wen: int = b._wen
	b._str_tile.pressed.emit()
	_check("首领前点击单升只扣一次且不打开面板", b._str_lv == 6 and b._wen == prep_wen - single_cost and b._str_menu == null)
	b._str_lv = 5
	b._wen = b._str_batch_cost() - 1
	b._refresh_str_tile()
	_check("首领前展示当前可负担等级数", b._str_tile.sub.contains("可升4级"))
	var partial_cost: int = b._str_cost_at(5) + b._str_cost_at(6) + b._str_cost_at(7) + b._str_cost_at(8)
	prep_wen = b._wen
	b._str_tile.pressed.emit()
	_check("首领前一键连升且不越过进阶", b._str_lv == 9 and b._wen == prep_wen - partial_cost and not b._str_pending)
	b._str_lv = 5
	b._wen = b._str_batch_cost()
	b._refresh_str_tile()
	b._str_tile.pressed.emit()
	_check("首领前足额仍可选批升", b._str_lv == 5 and b._str_menu != null and b._str_menu.visible)
	b._hide_str_menu()
	b._wen -= 1
	b._boss_spawned = true
	b._refresh_str_tile()
	_check("首领登场后恢复批升提示", b._str_tile.sub.contains("差1") and not b._str_tile.hot)
	# 恰好足额
	b._wen = b._str_batch_cost()
	b._refresh_str_tile()
	_check("足额点亮可批升", b._str_tile.sub.contains("可批升") and b._str_tile.hot)
	b._on_str_main()
	_check("主按钮打开强化面板", b._str_menu != null and b._str_menu.visible)
	_check("面板显示还差 0", b._str_menu_info.text.contains("还差 0"))
	# 连点不扣费
	var wen0: int = b._wen
	b._on_str_main(); b._on_str_main()
	_check("菜单已开时连点不扣费", b._wen == wen0)
	b._hide_str_menu()
	b._on_str_main()
	_check("关窗可重开且不扣费", b._str_menu.visible and b._wen == wen0)
	# 批升
	var cost: int = int(b._str_batch_cost())
	b._str_batch_upgrade()
	_check("批升到节点", b._str_lv == 10 and b._wen == wen0 - cost)
	# 待选时主按钮走进阶
	b._str_pending = true
	var aug_before: bool = b._str_pending
	b._on_str_main()
	_check("待选时主按钮打开进阶", b._str_pending == aug_before and b._str_layer != null and b._str_layer.visible)
	# 结算中点击无效
	b._run_over = true
	var lv0: int = int(b._str_lv)
	b._on_str_main()
	_check("结算中强化无效", b._str_lv == lv0)
	b._run_over = false
	# 同等级属性/文钱一致：批升 vs 单升（各用全新战斗）
	var ba = await _new_battle()
	var bb = await _new_battle()
	ba._wen = 100000
	bb._wen = 100000
	ba._on_str_tile()
	ba._str_batch_upgrade()
	for i in 10:
		bb._on_str_tile()
	_check("批升与单升等级一致", ba._str_lv == bb._str_lv)
	_check("批升与单升文钱一致", ba._wen == bb._wen)
	var h1: Dictionary = ba._core.hero
	var h2: Dictionary = bb._core.hero
	_check("批升与单升气血一致", is_equal_approx(float(h1.get("hp_max", 0.0)), float(h2.get("hp_max", 0.0))))
	_check("批升与单升攻击一致", is_equal_approx(float(h1.get("atk", 0.0)), float(h2.get("atk", 0.0))))
	print("PASS: strengthen savings prompt, batch UI and stat consistency" if fails.is_empty() else ("FAIL: " + str(fails)))
	quit(0 if fails.is_empty() else 1)

func _check(name: String, ok: bool) -> void:
	print(("[SAVE] PASS " if ok else "[SAVE] FAIL ") + name)
	if not ok: fails.append(name)
