extends Control
# ============================================================
# menu/series_home.gd —— 局外「系列」页（时空裂缝）
#   列表：11 条线的解锁/线章进度/击杀/彩蛋
#   详情：线章列表（阈值/已解锁）、已获彩蛋、明暗线状态
#   设计稿：docs/系列卡框架_数据结构与解锁_2026-12-02.md
# ============================================================
const UI := preload("res://shared/ui_kit.gd")
const P := preload("res://shared/ui_pal.gd")
const GameState := preload("res://shared/game_state.gd")
const LevelState := preload("res://shared/level_state.gd")
const SeriesData := preload("res://shared/series_data.gd")
const SeriesProgress := preload("res://shared/series_progress.gd")
const Audio := preload("res://shared/audio.gd")

var _pop: Control = null
var _cards_pop: Control = null

func _ready() -> void:
	GameState.ensure_loaded()
	LevelState.ensure_loaded()
	SeriesProgress.ensure_crack_starters()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	UI.bg(self)
	UI.app_bar(self, GameState.player_name, GameState.role_grade_cn(""), func() -> void: UI.open_settings(self))
	_build_head()
	_build_rows()
	UI.dock(self, "series", _on_dock)

func _build_head() -> void:
	UI.deco(self, "banner", Rect2(210, 86, 300, 60), 1.0)
	UI.label(self, "系 列", Vector2(0, 96), Vector2(720, 44), 34, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
	UI.deco(self, "divider", Rect2(250, 150, 220, 16), 0.9)
	var crack := LevelState.crack_available()
	var tip := "时空裂缝 · 已开启" if crack else "时空裂缝 · 未开启（先打通九关）"
	UI.label(self, tip, Vector2(0, 166), Vector2(720, 26), 17, P.DIM, HORIZONTAL_ALIGNMENT_CENTER)

func _build_rows() -> void:
	var crack := LevelState.crack_available()
	var y := 202.0
	for sid_v in SeriesData.series_ids():
		var sid := str(sid_v)
		var s: Dictionary = SeriesData.series(sid)
		var unlocked := SeriesProgress.is_unlocked(sid)
		var ch_total := SeriesData.chapters(sid).size()
		var ch_open := SeriesProgress.chapter_count(sid) if unlocked else 0
		var kills := SeriesProgress.series_kills(sid)
		var hidden_n := (SeriesProgress.hidden.get(sid, []) as Array).size()
		UI.panel(self, Rect2(40, y, 640, 74), P.PAPER_HI, 10, P.LINE, 1)
		UI.label(self, str(s.get("name", sid)), Vector2(58, y + 4), Vector2(140, 32), 24, P.INK)
		UI.label(self, str(s.get("cover_age", "")), Vector2(58, y + 40), Vector2(140, 22), 15, P.DIM)
		var stat := ""
		var hint := ""
		if not crack:
			stat = "裂缝未开启"
		elif not unlocked:
			stat = "未到开放章节（第 %d 章）" % int(s.get("open_chapter", 0))
		else:
			stat = "线章 %d/%d · 击杀 %d · 彩蛋 %d" % [ch_open, ch_total, kills, hidden_n]
			var nxt := _next_threshold(sid)
			var fails := int(SeriesProgress.fails.get(sid, 0))
			if SeriesProgress.is_finished(sid):
				hint = "明线已完成 · 终极卡已发"
			elif SeriesProgress.is_dark(sid):
				hint = "暗线已开启（走岔）"
			elif fails > 0:
				hint = ("下一章：%d 杀" % nxt if nxt > 0 else "全章完成") + " · 失败 %d/3" % fails
			else:
				hint = ("下一章：%d 杀" % nxt) if nxt > 0 else "全章完成 · 可拿终极"
		UI.label(self, stat, Vector2(200, y + 5), Vector2(340, 30), 18, P.INK if unlocked else P.DIM)
		if hint != "":
			UI.label(self, hint, Vector2(200, y + 40), Vector2(340, 22), 15, P.DIM)
		var b := UI.button(self, "详情" if unlocked else "—", Rect2(556, y + 17, 104, 40), 17,
			P.PAPER_HI, P.INK, Callable(), P.LINE, 1, 8)
		b.disabled = not unlocked
		b.pressed.connect(_open_detail.bind(sid))
		y += 82.0

func _next_threshold(sid: String) -> int:
	var k := SeriesProgress.series_kills(sid)
	for ch_v in SeriesData.chapters(sid):
		var c := int((ch_v as Dictionary).get("cost_kills", 0))
		if k < c:
			return c
	return -1

func _open_detail(sid: String) -> void:
	_close_detail()
	var s: Dictionary = SeriesData.series(sid)
	_pop = Control.new()
	_pop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pop)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.02, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_detail())
	_pop.add_child(dim)
	UI.panel(_pop, Rect2(48, 120, 624, 1040), P.PAPER, 12, P.GOLD, 2)
	UI.label(_pop, str(s.get("name", sid)), Vector2(0, 140), Vector2(720, 44), 30, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_pop, "%s · 线章 %d/%d · 彩蛋 %d" % [str(s.get("cover_age", "")),
		SeriesProgress.chapter_count(sid), SeriesData.chapters(sid).size(),
		(SeriesProgress.hidden.get(sid, []) as Array).size()],
		Vector2(0, 186), Vector2(720, 26), 16, P.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 232.0
	var kills := SeriesProgress.series_kills(sid)
	for ch_v in SeriesData.chapters(sid):
		var ch: Dictionary = ch_v
		var need := int(ch.get("cost_kills", 0))
		var ok := kills >= need
		UI.label(_pop, ("✓ " if ok else "· ") + str(ch.get("name", "")), Vector2(84, y), Vector2(300, 28), 20,
			P.INK if ok else P.DIM)
		UI.label(_pop, "%d 杀%s" % [need, "" if ok else "（还差 %d）" % (need - kills)],
			Vector2(380, y), Vector2(260, 28), 16, P.DIM)
		y += 44.0
	var hidden: Array = SeriesProgress.hidden.get(sid, [])
	var hidden_txt := "无"
	if not hidden.is_empty():
		hidden_txt = ""
		for i in hidden.size():
			hidden_txt += ("" if i == 0 else "、") + str(hidden[i])
	UI.label(_pop, "已获彩蛋：" + hidden_txt,
		Vector2(84, y + 6), Vector2(560, 28), 17, P.INK)
	UI.label(_pop, "明线：" + str(s.get("ultimate", "")) + "　暗线：" + str(s.get("dark_ultimate", "")),
		Vector2(84, y + 42), Vector2(560, 28), 17, P.DIM)
	var mstate := "已完成" if SeriesProgress.is_finished(sid) else "未完成"
	var dstate := "已开启" if SeriesProgress.is_dark(sid) else "未开启"
	UI.label(_pop, "明线状态：%s　暗线状态：%s　失败 %d/3" % [mstate, dstate, int(SeriesProgress.fails.get(sid, 0))],
		Vector2(84, y + 76), Vector2(560, 26), 16, P.DIM)
	UI.button(_pop, "卡表", Rect2(84, 930, 120, 40), 18, P.PAPER_HI, P.INK,
		func() -> void: _open_cards(sid), P.GOLD, 1, 8)
	UI.button(_pop, "×", Rect2(632, 128, 34, 30), 20, P.PAPER_HI, P.DIM, func() -> void: _close_detail(), P.LINE, 1, 8)

func _open_cards(sid: String) -> void:
	if _cards_pop != null:
		return
	var s: Dictionary = SeriesData.series(sid)
	_cards_pop = Control.new()
	_cards_pop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cards_pop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cards_pop)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.02, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_cards())
	_cards_pop.add_child(dim)
	UI.panel(_cards_pop, Rect2(36, 120, 648, 1040), P.PAPER, 12, P.GOLD, 2)
	UI.label(_cards_pop, "卡表 · " + str(s.get("name", sid)), Vector2(0, 136), Vector2(720, 42), 28, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 196.0
	var rows := 0
	for cid_v in SeriesData.SERIES_CARDS.keys():
		var c: Dictionary = SeriesData.SERIES_CARDS[cid_v]
		if str(c.get("series", "")) != sid:
			continue
		if str(c.get("rarity", "")) == "hidden" and not (SeriesProgress.hidden.get(sid, []) as Array).has(str(c.get("name", ""))):
			continue
		if rows >= 22:
			break
		var e: Dictionary = SeriesData.card_entry(str(cid_v))
		var tag: String = SeriesData.rarity_label(str(cid_v))
		var ek := SeriesData.egg_kind(str(cid_v))
		if ek != "":
			tag += "·" + ek
		UI.label(_cards_pop, str(c.get("name", "")), Vector2(64, y), Vector2(230, 28), 18, P.INK)
		UI.label(_cards_pop, "[" + tag + "] " + str(e.get("own_text", "")), Vector2(300, y), Vector2(360, 28), 15, P.DIM)
		y += 36.0
		rows += 1
	UI.button(_cards_pop, "×", Rect2(636, 128, 34, 30), 20, P.PAPER_HI, P.DIM, func() -> void: _close_cards(), P.LINE, 1, 8)

func _close_cards() -> void:
	if _cards_pop != null:
		_cards_pop.queue_free()
		_cards_pop = null

func _close_detail() -> void:
	if _pop != null:
		_pop.queue_free()
		_pop = null

func _on_dock(key: String) -> void:
	if not UI.navigation_available(self):
		return
	Audio.sfx("ui_click", -6.0)
	match key:
		"start":
			UI.navigate(self, "res://menu/main_home.tscn")
		"role":
			UI.navigate(self, "res://menu/character_home.tscn")
		"god":
			UI.navigate(self, "res://menu/partner_home.tscn")
		"curio":
			UI.navigate(self, "res://menu/curio_home.tscn")
