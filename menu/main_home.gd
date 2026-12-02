extends Control
# ============================================================
# menu/main_home.gd —— 主界面（半图半控件 · 画卷从上至下铺开）
#   骨架 shared/ui_kit.gd：顶栏 0–90 / 页头 90–152 / 内容 152–1176 / 底栏 1176–1280
# ============================================================
const UI := preload("res://shared/ui_kit.gd")
const P := preload("res://shared/ui_pal.gd")
const GameState := preload("res://shared/game_state.gd")
const LevelState := preload("res://shared/level_state.gd")
const Audio := preload("res://shared/audio.gd")
const SaveFile := preload("res://shared/save_file.gd")
const ForgeData := preload("res://shared/forge_data.gd")
const CL := preload("res://shared/chapter_levels.gd")
const CP := preload("res://shared/chapter_progress.gd")
const SP := preload("res://shared/series_progress.gd")
const ART_RECT := Rect2(80, 282, 560, 600)
# 九关画卷：每关一幅，与战斗背景（kushou/battle_ui.gd 的 BgArt）场景对应
const STAGE_ART := [
	preload("res://assets/art/ui/stage_1.png"),   # 1 村口小道
	preload("res://assets/art/ui/stage_3.png"),   # 2 雨中古渡（原第三关）
	preload("res://assets/art/ui/stage_4.png"),   # 3 石窟藏锋
	preload("res://assets/art/ui/stage_5.png"),   # 4 雪山绝顶
	preload("res://assets/art/ui/stage_6.png"),   # 5 夜院回廊
	preload("res://assets/art/ui/stage_7.png"),   # 6 断崖险关
	preload("res://assets/art/ui/stage_8.png"),   # 7 地牢深处
	preload("res://assets/art/ui/stage_9.png"),   # 8 旧村夜战
	preload("res://assets/art/ui/stage_10.png"),  # 9 竹苑终局
]

var _stage := 0
var _diff := 0
var _title_lb: Label = null
var _art_rect: TextureRect = null
var _art_clip: Control = null
var _arrow_l: Control = null
var _arrow_r: Control = null
var _tabs: Array = []
var _settings: Control = null
var _save_warning: Label

func _ready() -> void:
	GameState.ensure_loaded()
	Audio.play_menu_music()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	UI.bg(self)
	UI.app_bar(self, GameState.player_name, "玄品", _open_settings)
	# 默认停在当前所在关（不超过已解锁）
	LevelState.ensure_loaded()
	LevelState.chapter_run = 0
	LevelState.waves_override = 0
	_stage = clampi(LevelState.current_level - 1, 0, clampi(LevelState.max_unlocked, 1, LevelState.LEVELS.size()) - 1)
	_build_head()
	_build_tabs()
	_build_stage_art()
	_build_info()
	_build_start_btn()
	UI.dock(self, "start", _on_dock)
	_refresh()
	_unroll(0.0)
	_save_warning = UI.label(self, "", Vector2(24, 228), Vector2(672, 44), 19, P.SEAL, HORIZONTAL_ALIGNMENT_CENTER)
	_check_save_before_start()

# ---------------- 页头：只剩关名 ----------------
func _build_head() -> void:
	_title_lb = UI.label(self, "", Vector2(72, 98), Vector2(576, 48), 30, P.INK, HORIZONTAL_ALIGNMENT_CENTER)

func _change_stage(d: int) -> void:
	if not UI.navigation_available(self): return
	LevelState.ensure_loaded()
	var n := clampi(LevelState.max_unlocked, 1, LevelState.LEVELS.size())
	_stage = wrapi(_stage + d, 0, n)
	Audio.sfx("ui_click", -8.0)
	_refresh()
	_unroll(0.0)

# ---------------- 难度 ----------------
func _build_tabs() -> void:
	for i in 2:
		var b := Button.new()
		b.text = "普 通" if i == 0 else "精 英"
		b.position = Vector2(150.0 if i == 0 else 370.0, 168)
		b.size = Vector2(200, 52)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func() -> void:
			if not UI.navigation_available(self): return
			Audio.sfx("ui_click", -8.0)
			if i == 1:
				# 精英难度尚未开放：保持普通，提示一下，避免死按钮
				_toast_main("精英难度敬请期待")
				return
			_diff = i
			_style_tabs())
		add_child(b)
		_tabs.append(b)
	var cb := UI.button(self, "章 节", Rect2(585, 168, 105, 52), 20, P.PAPER_HI, P.INK,
		func() -> void:
			if not UI.navigation_available(self): return
			_open_chapters(), P.GOLD, 1, 8)
	cb.focus_mode = Control.FOCUS_NONE
	_style_tabs()

# ---------------- 章节面板（只读） ----------------
var _chapter_pop: Control = null

func _open_chapters() -> void:
	if _chapter_pop != null:
		return
	_chapter_pop = Control.new()
	_chapter_pop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chapter_pop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_chapter_pop)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.02, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_chapters())
	_chapter_pop.add_child(dim)
	UI.panel(_chapter_pop, Rect2(40, 150, 640, 1000), P.PAPER, 12, P.GOLD, 2)
	UI.label(_chapter_pop, "章 节", Vector2(0, 166), Vector2(720, 44), 30, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(_chapter_pop, "共 %d 章 · %d 关" % [LevelState.CHAPTERS.size(), CL.total_levels()],
		Vector2(0, 210), Vector2(720, 24), 16, P.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var y := 248.0
	var first := 1
	for i in LevelState.CHAPTERS.size():
		var ch: Dictionary = LevelState.CHAPTERS[i]
		var n := int(ch.get("levels", 10))
		var openable := CP.chapter_unlocked(i + 1)
		var done := CP.cleared_count(i + 1)
		var state := "可进入" if i == 0 else ("已通 %d/10" % done if openable else "待开放")
		UI.label(_chapter_pop, "第 %d 章　%s" % [i + 1, str(ch.get("name", ""))],
			Vector2(76, y), Vector2(300, 28), 19, P.INK if i == 0 else P.DIM)
		UI.label(_chapter_pop, "%d 关（%d–%d）　%s" % [n, first, first + n - 1, state],
			Vector2(360, y), Vector2(210, 28), 16, P.GOLD if i == 0 else P.DIM)
		var bb := UI.button(_chapter_pop, "进入" if openable else "待开放", Rect2(576, y - 2, 88, 32), 16,
			P.PAPER_HI, P.INK if openable else P.DIM, Callable(), P.LINE, 1, 8)
		bb.disabled = not openable
		bb.pressed.connect(_start_chapter.bind(i + 1))
		first += n
		y += 52.0
	UI.button(_chapter_pop, "×", Rect2(632, 158, 34, 30), 20, P.PAPER_HI, P.DIM,
		func() -> void: _close_chapters(), P.LINE, 1, 8)

func _start_chapter(ci: int) -> void:
	if not CP.chapter_unlocked(ci):
		_toast_main("该章尚未开放")
		return
	_close_chapters()
	SP.unlock_for_chapter(ci)   # 该章对应的系列线在进入时激活
	LevelState.chapter_run = ci
	if ci <= 1:
		LevelState.chapter_level = 1
		LevelState.waves_override = 0
		LevelState.current_level = clampi(_stage + 1, 1, LevelState.LEVELS.size())
	else:
		var first := 1
		for i in ci - 1:
			first += int(LevelState.CHAPTERS[i].get("levels", 10))
		var lvl := CP.start_level(ci)
		LevelState.chapter_level = lvl
		LevelState.waves_override = CL.waves(first + lvl - 1)
		LevelState.current_level = LevelState.LEVELS.size()
	UI.navigate(self, "res://menu/loading.tscn")

func _close_chapters() -> void:
	if _chapter_pop != null:
		_chapter_pop.queue_free()
		_chapter_pop = null

# 轻提示（主界面用）
func _toast_main(t: String) -> void:
	var l := UI.label(self, t, Vector2(60, 900), Vector2(600, 44), 22, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
	if l == null:
		return
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.z_index = 120
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.6)
	tw.tween_callback(func() -> void:
		if is_instance_valid(l):
			l.queue_free())

func _style_tabs() -> void:
	for i in _tabs.size():
		var b: Button = _tabs[i]
		var on := i == _diff
		var sb := StyleBoxFlat.new()
		sb.bg_color = P.SEAL if on else P.PAPER_HI
		sb.set_corner_radius_all(10)
		sb.border_color = Color(P.GOLD.r, P.GOLD.g, P.GOLD.b, 0.9) if on else P.LINE
		sb.set_border_width_all(2)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_color_override("font_color", Color(0.980, 0.929, 0.839) if on else P.DIM)
		b.add_theme_color_override("font_hover_color", Color(0.980, 0.929, 0.839) if on else P.DIM)

# ---------------- 画（可卷起 / 铺开） ----------------
func _build_stage_art() -> void:
	_art_clip = Control.new()
	_art_clip.position = ART_RECT.position
	_art_clip.size = Vector2(ART_RECT.size.x, 0)
	_art_clip.clip_contents = true
	_art_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art_clip)
	var card := Panel.new()
	card.position = Vector2.ZERO
	card.size = ART_RECT.size
	var csb := StyleBoxFlat.new()
	csb.bg_color = P.PAPER_HI
	csb.set_corner_radius_all(2)
	card.add_theme_stylebox_override("panel", csb)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_clip.add_child(card)
	_art_rect = TextureRect.new()
	_art_rect.position = Vector2(4, 4)
	_art_rect.size = ART_RECT.size - Vector2(8, 8)
	_art_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_clip.add_child(_art_rect)
	var frame := Panel.new()
	frame.position = Vector2(1, 1)
	frame.size = ART_RECT.size - Vector2(2, 2)
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0, 0, 0, 0)
	fsb.border_color = Color(0.769, 0.659, 0.431)
	fsb.set_border_width_all(3)
	frame.add_theme_stylebox_override("panel", fsb)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_clip.add_child(frame)
	# 两侧大箭头
	_arrow_l = UI.chevron(-1, Rect2(0, ART_RECT.position.y + ART_RECT.size.y * 0.5 - 80, 72, 160),
		func() -> void: _change_stage(-1))
	_arrow_r = UI.chevron(1, Rect2(648, ART_RECT.position.y + ART_RECT.size.y * 0.5 - 80, 72, 160),
		func() -> void: _change_stage(1))
	add_child(_arrow_l)
	add_child(_arrow_r)

func _unroll(delay: float) -> void:
	if _art_clip == null:
		return
	_art_clip.size = Vector2(ART_RECT.size.x, 0)
	if _arrow_l != null:
		_arrow_l.modulate.a = 0.0
	if _arrow_r != null:
		_arrow_r.modulate.a = 0.0
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(_art_clip, "size:y", ART_RECT.size.y, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_reveal_arrows)

func _reveal_arrows() -> void:
	if not UI.navigation_available(self): return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_arrow_l, "modulate:a", 1.0, 0.25)
	tw.tween_property(_arrow_r, "modulate:a", 1.0, 0.25)

# ---------------- 关卡信息 ----------------
var _info_vals: Array = []

func _build_info() -> void:
	for i in 2:
		var y := 942.0 + float(i) * 68.0
		UI.panel(self, Rect2(24, y, 672, 56), Color(0.969, 0.949, 0.910), 10, Color(0.804, 0.745, 0.647), 1)
		UI.label(self, "当 前 关 卡" if i == 0 else "解 锁 进 度", Vector2(44, y), Vector2(160, 56), 20, P.DIM)
		_info_vals.append(UI.label(self, "—", Vector2(240, y), Vector2(420, 56), 20, Color(0.675, 0.635, 0.576)))

# ---------------- 开始游戏 ----------------
var _start_btn: Button = null
var _start_hint: Tween

func _build_start_btn() -> void:
	_start_btn = UI.button(self, "开 始 游 戏", Rect2(150, 1076, 420, 82), 32,
		P.SEAL, Color(0.980, 0.929, 0.839), _start_level, Color(P.GOLD.r, P.GOLD.g, P.GOLD.b, 0.95), 3, 12)
	if _start_btn != null:
		_start_btn.z_index = 20

func _start_level() -> void:
	if not UI.navigation_available(self) or not _check_save_before_start():
		return
	Audio.sfx("ui_click", -6.0)
	LevelState.ensure_loaded()
	LevelState.current_level = _stage + 1
	UI.navigate(self, "res://menu/loading.tscn")

func _check_save_before_start() -> bool:
	var recovered := SaveFile.recover() == OK
	if recovered:
		GameState.ensure_loaded()
		LevelState.ensure_loaded()
		ForgeData.load_game()
	var ready := recovered and not SaveFile.has_read_failures()
	_start_btn.disabled = not ready
	_save_warning.visible = not ready
	if not ready:
		_save_warning.text = "存档读取异常，已暂停开始游戏以保护进度。" if recovered else "首通奖励待恢复，已暂停开始游戏以保护进度。"
	return ready

# 底栏「开始」在主界面只提醒：已经在关卡界面，用下方大按钮开始
func _pulse_start_btn() -> void:
	if _start_btn == null or _start_btn.disabled:
		return
	if _start_hint != null and _start_hint.is_valid():
		_start_hint.kill()
	_start_hint = create_tween()
	_start_hint.tween_property(_start_btn, "scale", Vector2(1.06, 1.06), 0.10)
	_start_hint.tween_property(_start_btn, "scale", Vector2.ONE, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_start_btn.pivot_offset = _start_btn.size * 0.5

# ---------------- 底栏 ----------------
func _on_dock(key: String) -> void:
	if not UI.navigation_available(self): return
	Audio.sfx("ui_click", -6.0)
	match key:
		"role":
			UI.navigate(self, "res://menu/character_home.tscn")
		"god":
			UI.navigate(self, "res://menu/partner_home.tscn")
		"curio":
			UI.navigate(self, "res://menu/curio_home.tscn")
		"series":
			UI.navigate(self, "res://menu/series_home.tscn")
		"start":
			# 底栏「开始」只负责来到关卡界面；真正开始用下方大按钮
			_pulse_start_btn()

# ---------------- 刷新 ----------------

func _refresh() -> void:
	LevelState.ensure_loaded()
	var n := clampi(LevelState.max_unlocked, 1, LevelState.LEVELS.size())
	_stage = clampi(_stage, 0, n - 1)
	LevelState.current_level = _stage + 1
	var cfg: Dictionary = LevelState.config(_stage + 1)
	if _title_lb != null:
		_title_lb.text = str(cfg.get("name", "第 %d 关" % (_stage + 1)))
	if _art_rect != null and not STAGE_ART.is_empty():
		_art_rect.texture = STAGE_ART[clampi(_stage, 0, STAGE_ART.size() - 1)]
	if _info_vals.size() == 2:
		(_info_vals[0] as Label).text = "第 %d 关" % (_stage + 1)
		(_info_vals[1] as Label).text = "已解锁 %d/10" % n

# ---------------- 设置 ----------------
func _open_settings() -> void:
	Audio.sfx("ui_open", -8.0)
	UI.open_settings(self)
