extends Control
# ============================================================
# menu/curio_home.gd —— 局外「奇物」页
#   版式：复用主界面顶栏(UI.app_bar) + 底栏(UI.dock，新增 curio 页签)
#   内容：轮播三卡 + 名称/类型 + 五档强化路线 + 当前档效果 + 携带/卸下
#   交互：点两侧卡切换、点中间卡弹进阶路线、单槽携带
#   设计稿：docs/奇物_设计稿.md
# ============================================================
const UI := preload("res://shared/ui_kit.gd")
const P := preload("res://shared/ui_pal.gd")
const GameState := preload("res://shared/game_state.gd")
const CurioData := preload("res://shared/curio_data.gd")
const Audio := preload("res://shared/audio.gd")
const FONT := preload("res://fonts/ink.ttf")

var _ids: Array = []
var _sel := 0
var _cards: Array = []
var _name_lb: Label = null
var _type_lb: Label = null
var _trigger_lb: Label = null
var _fx_lb: Label = null
var _next_lb: Label = null
var _status_lb: Label = null
var _equip_btn: Button = null
var _pips = null
var _pop: Control = null

func _ready() -> void:
	GameState.ensure_loaded()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UI.theme()
	var body_font := SystemFont.new()
	body_font.font_names = ["Noto Sans CJK SC", "Microsoft YaHei UI", "PingFang SC", "Noto Sans SC"]
	body_font.fallbacks = [ThemeDB.fallback_font, FONT]
	theme.default_font = body_font
	UI.bg(self)
	UI.app_bar(self, GameState.player_name, GameState.role_grade_cn(""), func() -> void: UI.open_settings(self))
	_ids = CurioData.order()
	_sel = maxi(0, _ids.find(GameState.curio_id))
	_build_head()
	_build_cards()
	_build_detail()
	UI.dock(self, "curio", _on_dock)
	_refresh()

func _build_head() -> void:
	UI.deco(self, "banner", Rect2(210, 86, 300, 60), 1.0)
	UI.label(self, "奇 物", Vector2(0, 96), Vector2(720, 44), 34, P.INK, HORIZONTAL_ALIGNMENT_CENTER).add_theme_font_override("font", FONT)
	UI.deco(self, "divider", Rect2(250, 150, 220, 16), 0.9)

# ---------------- 轮播 ----------------
func _build_cards() -> void:
	for i in 3:
		var c := CurioCard.new()
		if i == 1:
			c.position = Vector2(210, 186)
			c.size = Vector2(300, 380)
			c.big = true
		else:
			c.position = Vector2(18 if i == 0 else 530, 220)
			c.size = Vector2(172, 250)
			c.faded = true
			c.caption = UI.label(c, "", Vector2(8, 204), Vector2(156, 30), 20, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
			c.caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		_cards.append(c)
		var side := i
		c.pressed.connect(func() -> void: _on_card(side))

func _on_card(i: int) -> void:
	if _pop != null or not UI.navigation_available(self): return
	Audio.sfx("ui_click", -8.0)
	if i == 1:
		_open_pop()
	else:
		var n := _ids.size()
		_sel = wrapi(_sel + (-1 if i == 0 else 1), 0, n)
		_refresh()
		UI.Motion.pop(_cards[1])

func _refresh() -> void:
	var n := _ids.size()
	if n <= 0:
		return
	var order := [wrapi(_sel - 1, 0, n), _sel, wrapi(_sel + 1, 0, n)]
	for i in 3:
		var cid := str(_ids[order[i]])
		var cd := CurioData.get_curio(cid)
		var c: CurioCard = _cards[i]
		c.curio_id = cid
		c.glyph = str(cd.get("glyph", "?"))
		c.icon = "res://assets/gen/icons/curio_%s.png" % cid
		if c.caption != null:
			c.caption.text = str(cd.get("name", ""))
		c.equipped = GameState.curio_id == cid
		c.queue_redraw()
	var cur := str(_ids[_sel])
	var info := CurioData.get_curio(cur)
	var lv := GameState.curio_level(cur)
	_name_lb.text = str(info.get("name", ""))
	var is_active := str(info.get("type", "")) == "主动"
	var cd_s := CurioData.cooldown(cur, lv)
	_type_lb.text = ("主动 · 自动触发 · 冷却 %d 秒" % int(cd_s)) if is_active else "被动奇物"
	_trigger_lb.text = str(info.get("trig", ""))
	if _pips != null:
		_pips.lv = lv
		_pips.queue_redraw()
	_fx_lb.text = "Lv %d · %s" % [lv, CurioData.level_text(cur, lv)]
	if lv < 5:
		_next_lb.text = "Lv%d 下一档：%s" % [lv + 1, CurioData.level_text(cur, lv + 1)]
	else:
		_next_lb.text = "已满级"
	var equipped := GameState.curio_id == cur
	_equip_btn.text = "卸 下 奇 物" if equipped else "携 带 此 奇 物"
	_apply_equip_style(equipped)
	var worn := CurioData.get_curio(GameState.curio_id)
	_set_status("已携带 · " + str(worn.get("name", "")) if not worn.is_empty() else "单局可携带一件奇物")

func _apply_equip_style(equipped: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(14)
	if equipped:
		sb.bg_color = P.PAPER_HI
		sb.border_color = Color(0.549, 0.470, 0.345)
		sb.set_border_width_all(3)
	else:
		sb.bg_color = P.DARK
		sb.border_color = P.GOLD_HI
		sb.set_border_width_all(2)
	for st in ["normal", "hover", "pressed"]:
		_equip_btn.add_theme_stylebox_override(st, sb)
	_equip_btn.add_theme_color_override("font_color", Color(0.353, 0.282, 0.173) if equipped else P.GOLD_HI)
	_equip_btn.add_theme_color_override("font_hover_color", Color(0.353, 0.282, 0.173) if equipped else P.GOLD_HI)

# ---------------- 详情 ----------------
func _build_detail() -> void:
	_name_lb = UI.label(self, "", Vector2(0, 592), Vector2(720, 56), 44, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
	_name_lb.add_theme_font_override("font", FONT)
	var pill := Panel.new()
	pill.position = Vector2(170, 646)
	pill.size = Vector2(380, 36)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.910, 0.886, 0.804)
	psb.set_corner_radius_all(16)
	psb.border_color = Color(0.722, 0.659, 0.533)
	psb.set_border_width_all(1)
	pill.add_theme_stylebox_override("panel", psb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)
	_type_lb = UI.label(self, "", Vector2(170, 646), Vector2(380, 36), 19, Color(0.306, 0.259, 0.196), HORIZONTAL_ALIGNMENT_CENTER)
	_trigger_lb = UI.label(self, "", Vector2(30, 692), Vector2(660, 32), 20, P.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(self, "强化路线", Vector2(52, 738), Vector2(200, 36), 24, P.INK)
	UI.button(self, "查看进阶", Rect2(504, 734, 164, 44), 20, P.PAPER_HI, P.INK, _open_pop, P.GOLD)
	_pips = CurioPips.new()
	_pips.position = Vector2(40, 780)
	_pips.size = Vector2(640, 51)
	add_child(_pips)
	# 效果区
	var box := Panel.new()
	box.position = Vector2(40, 842)
	box.size = Vector2(640, 148)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = P.PAPER_HI
	bsb.set_corner_radius_all(14)
	bsb.border_color = Color(0.753, 0.698, 0.588)
	bsb.set_border_width_all(2)
	box.add_theme_stylebox_override("panel", bsb)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_fx_lb = UI.label(self, "", Vector2(62, 855), Vector2(596, 60), 23, P.INK)
	_fx_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_next_lb = UI.label(self, "", Vector2(62, 924), Vector2(596, 54), 20, P.DIM)
	_next_lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 携带/卸下
	_equip_btn = UI.button(self, "", Rect2(150, 1004, 420, 84), 28, Color(0, 0, 0, 0), P.GOLD_HI, _on_equip)
	_status_lb = UI.label(self, "", Vector2(40, 1102), Vector2(640, 42), 20, P.DIM, HORIZONTAL_ALIGNMENT_CENTER)

func _set_status(text: String, failed := false) -> void:
	_status_lb.text = text
	_status_lb.add_theme_color_override("font_color", P.SEAL if failed else P.DIM)

func _on_equip() -> void:
	if not UI.navigation_available(self): return
	var cur := str(_ids[_sel])
	var removing := GameState.curio_id == cur
	var success := GameState.curio_unequip() if removing else GameState.curio_equip(cur)
	if not success:
		_set_status("保存失败 · 请重试", true)
		UI.Motion.reject_button(_equip_btn)
		return
	_refresh()
	_set_status("已卸下 · 下一局生效" if removing else "已携带 · 下一局生效")

# ---------------- 进阶路线弹窗 ----------------
func _open_pop() -> void:
	if _pop != null or not UI.navigation_available(self): return
	_pop = Control.new()
	var popup := _pop
	_pop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pop.mouse_filter = Control.MOUSE_FILTER_STOP
	_pop.z_index = 40
	add_child(_pop)
	var dim := ColorRect.new()
	dim.color = Color(0.235, 0.196, 0.157, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_close_pop(popup))
	_pop.add_child(dim)
	var cur := str(_ids[_sel])
	var info := CurioData.get_curio(cur)
	var holder := Control.new()
	holder.position = Vector2(60, 170)
	holder.size = Vector2(600, 950)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pop.add_child(holder)
	var pn := Panel.new()
	pn.position = Vector2.ZERO
	pn.size = Vector2(600, 950)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.988, 0.969, 0.925)
	psb.set_corner_radius_all(18)
	psb.border_color = P.GOLD
	psb.set_border_width_all(3)
	pn.add_theme_stylebox_override("panel", psb)
	holder.add_child(pn)
	var lv := GameState.curio_level(cur)
	UI.label(holder, str(info.get("name", "")) + " · 进阶路线", Vector2(48, 24), Vector2(504, 48), 30, P.INK, HORIZONTAL_ALIGNMENT_CENTER)
	UI.label(holder, "当前 Lv%d · 强化下一局生效" % lv, Vector2(30, 70), Vector2(540, 32), 20, P.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var arr: Array = info.get("lv", [])
	for i in arr.size():
		var on := (i + 1) <= lv
		var row := Panel.new()
		row.position = Vector2(30, 108 + i * 140)
		row.size = Vector2(540, 128)
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(0.965, 0.933, 0.871) if on else Color(0.933, 0.902, 0.839)
		rsb.set_corner_radius_all(12)
		rsb.border_color = P.GOLD if on else Color(0.769, 0.714, 0.604)
		rsb.set_border_width_all(2 if on else 1)
		row.add_theme_stylebox_override("panel", rsb)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(row)
		var circle := LvDot.new()
		circle.position = Vector2(16, 36)
		circle.size = Vector2(56, 56)
		circle.lv = i + 1
		circle.on = on
		row.add_child(circle)
		var txt := str(arr[i])
		var tl := UI.label(row, txt, Vector2(88, 16), Vector2(426, 78), 23, P.INK)
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if lv == i + 1:
			UI.label(row, "当前", Vector2(88, 93), Vector2(426, 26), 18, P.SEAL)
		elif lv == i:
			UI.label(row, "下一档", Vector2(88, 93), Vector2(426, 26), 18, P.DIM)
	var up := UI.button(holder, "强 化", Rect2(40, 836, 520, 72), 28, P.DARK, P.GOLD_HI, Callable())
	up.disabled = lv >= 5
	if up.disabled:
		up.text = "已满级"
	up.pressed.connect(func() -> void:
		if not _popup_current(popup) or up.disabled:
			return
		up.disabled = true
		if GameState.curio_upgrade(cur):
			Audio.sfx("levelup", -8.0)
			_close_pop()
			_refresh()
			_set_status("强化至 Lv%d · 下一局生效" % (lv + 1))
		else:
			up.disabled = false
			up.text = "保存失败 · 点此重试"
			UI.Motion.reject_button(up))
	var close := UI.button(holder, "×", Rect2(548, 18, 40, 40), 26, Color(0, 0, 0, 0), P.DIM, _close_pop.bind(popup))
	close.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	close.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	close.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	UI.Motion.present(popup, holder)

func _popup_current(popup: Control) -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and is_instance_valid(popup) and _pop == popup and not popup.is_queued_for_deletion()

func _close_pop(expected: Control = null) -> void:
	if expected != null and not _popup_current(expected):
		return
	if _pop != null and is_instance_valid(_pop):
		_pop.hide()
		_pop.queue_free()
	_pop = null

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		handle_back_request()

func handle_back_request() -> void:
	if not UI.navigation_available(self): return
	var settings := get_node_or_null("SettingsOv") as Control
	if is_instance_valid(settings):
		settings.hide()
		settings.queue_free()
	elif _pop != null:
		_close_pop()
	else:
		_on_dock("start")

func _on_dock(key: String) -> void:
	if not UI.navigation_available(self): return
	if key == "curio":
		return
	Audio.sfx("ui_click", -6.0)
	match key:
		"role":
			UI.navigate(self, "res://menu/character_home.tscn")
		"god":
			UI.navigate(self, "res://menu/partner_home.tscn")
		"start":
			UI.navigate(self, "res://menu/main_home.tscn")
		"series":
			UI.navigate(self, "res://menu/series_home.tscn")

# ---------------- 子控件 ----------------
class CurioCard extends Control:
	signal pressed
	var glyph := "?"
	var icon := "":
		set(path):
			if icon == path:
				return
			icon = path
			_tex = load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null
	var curio_id := ""
	var equipped := false
	var big := false
	var faded := false
	var caption: Label
	var _tex: Texture2D = null
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			accept_event()
	func _draw() -> void:
		var gold := Color(0.776, 0.612, 0.259)
		var line := Color(0.690, 0.635, 0.533)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.988, 0.973, 0.933) if big else Color(0.973, 0.957, 0.918)
		sb.set_corner_radius_all(16)
		sb.border_color = gold if big else line
		sb.set_border_width_all(4 if big else 2)
		sb.shadow_color = Color(0.18, 0.12, 0.07, 0.18 if big else 0.11)
		sb.shadow_size = 8 if big else 4
		sb.shadow_offset = Vector2(0, 5 if big else 3)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var r := minf(size.x, size.y) * (0.33 if big else 0.30)
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		draw_circle(c, r, Color(0.941, 0.906, 0.827))
		draw_arc(c, r, 0.0, TAU, 40, Color(0.721, 0.659, 0.533), 2.0)
		var f := preload("res://fonts/ink.ttf")
		if _tex != null:
			var side := r * 2.3
			draw_texture_rect(_tex, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false,
				Color(1, 1, 1, 0.78 if faded else 1.0))
		else:
			var fs := int(r * 0.95)
			var tw := f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
			draw_string(f, c + Vector2(-tw.x * 0.5, tw.y * 0.32), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.227, 0.180, 0.125))
		if big and equipped:
			var tag := Rect2(size.x - 80, 10, 72, 34)
			draw_rect(tag, Color(0.549, 0.196, 0.149))
			draw_string(f, tag.position + Vector2(6, 24), "已携带", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.980, 0.957, 0.902))

class CurioPips extends Control:
	var lv := 1
	func _draw() -> void:
		var f := preload("res://fonts/ink.ttf")
		var xs := [56.0, 188.0, 320.0, 452.0, 584.0]
		for i in xs.size():
			var x: float = xs[i]
			var on := (i + 1) <= lv
			if i < xs.size() - 1:
				var nx: float = xs[i + 1]
				draw_line(Vector2(x + 22, 26), Vector2(nx - 22, 26),
					Color(0.776, 0.612, 0.259) if (i + 1) < lv else Color(0.800, 0.761, 0.682), 4.0)
			draw_circle(Vector2(x, 26), 22.0, Color(0.776, 0.612, 0.259) if on else Color(0.988, 0.973, 0.933))
			draw_arc(Vector2(x, 26), 22.0, 0.0, TAU, 32, Color(0.596, 0.533, 0.416), 3.0)
			var s := str(i + 1)
			var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
			draw_string(f, Vector2(x - tw.x * 0.5, 34), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22,
				Color(0.988, 0.965, 0.910) if on else Color(0.486, 0.439, 0.361))

class LvDot extends Control:
	var lv := 1
	var on := false
	func _draw() -> void:
		var c := Vector2(28, 28)
		draw_circle(c, 26.0, Color(0.776, 0.612, 0.259) if on else Color(0.816, 0.769, 0.675))
		draw_arc(c, 26.0, 0.0, TAU, 32, Color(0.596, 0.533, 0.416), 2.0)
		var f := preload("res://fonts/ink.ttf")
		var s := str(lv)
		var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
		draw_string(f, Vector2(28 - tw.x * 0.5, 38), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 28,
			Color(0.988, 0.965, 0.910) if on else Color(0.514, 0.463, 0.384))
