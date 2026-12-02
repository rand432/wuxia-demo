class_name LevelState
extends RefCounted

const SaveFile := preload("res://shared/save_file.gd")

# 九关教学关配置。波数、按钮显隐、后续卡池/掉落/教学都从这里取。
#   v3（用户："直接移除第二关，九关教学"）：原第二关（10 波、无新功能）删除；
#   · 抽卡并进第一关（本质是抽卡，不能挪后）；第一关 3 → 4 波，一波动一件事：强化 / 抽卡 / 进阶 / 玉壶
#   · 其余关卡整体前移一位（原第三关 = 新第二关 …）
const LEVELS := [
	{"waves": 4,  "name": "第一关 · 教学",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true}},
	{"waves": 12, "name": "第二关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true}},
	{"waves": 15, "name": "第三关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true, "challenge": true}},
	{"waves": 18, "name": "第四关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true, "challenge": true, "mate": true}},
	{"waves": 20, "name": "第五关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true, "challenge": true, "mate": true, "market": true}},
	{"waves": 18, "name": "第六关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true, "challenge": true, "mate": true, "market": true}},
	{"waves": 18, "name": "第七关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true, "challenge": true, "mate": true, "market": true}},
	{"waves": 18, "name": "第八关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true, "challenge": true, "mate": true, "market": true}},
	{"waves": 18, "name": "第九关",
		"show": {"strengthen": true, "curio": true, "draw": true, "crystal": true, "treasure": true, "challenge": true, "mate": true, "market": true}},
]

# ============================================================
# 九关新功能解锁表 —— **唯一事实来源**
#   与 docs/困兽_九关教学关_设计原则.md 的「痛点 → 操作」表逐条对应。
#   任何系统要判断"这个功能现在开没开"，都必须走 has_feature()，
#   不要再在别处写 current_level >= N 的零散判断。
# ============================================================
const FEATURE_LEVEL := {
	# 第 1 关：强化 / 进阶 / 玉壶 / 抽卡（抽卡是本质，必须在第一关）
	"strengthen": 1, "advance": 1, "curio": 1, "draw": 1, "crystal": 1, "growth": 1,
	# 第 2 关：宝物 / 经济线
	"treasure": 2, "economy": 2,
	# 第 3 关：奇遇 / 挑战 / 危途
	"encounter": 3, "challenge": 3, "peril": 3,
	# 第 4 关：请神 / 家传卡
	"god": 4, "ancestor": 4, "mate": 4,
	# 第 5 关：黑市 / 高级卡
	"market": 5, "advanced": 5,
	# 第 6 关：特级 / 装备材料
	"special": 6,
	# 第 7 关：装备 / 锻造
	"equip": 7, "forge": 7,
	# 第 8 关：角色进阶
	"role_advance": 8,
	# 第 9 关：新奇物 / 新卡组
	"new_curio": 9, "new_cards": 9,
}

static func has_feature(kind: String, level: int = -1) -> bool:
	var lv2 := current_level if level < 0 else level
	return lv2 >= int(FEATURE_LEVEL.get(kind, 1))

# 10 系分线：成长 4 / 经济 4 / 危途 2（挑战 peril 已从经济线移过来）
const LINE_GROWTH := ["atk", "def", "hp", "mp"]
const LINE_ECON := ["gold", "crystal", "exp", "bounty"]
const LINE_DANGER := ["swarm", "peril"]

# 首通掉落（6/7/8/9 关给实物）；实际系统未做的先留字段，文案照设计
const FIRST_REWARDS := {
	1: {"preview": {"wen": 200}, "text": "下一关经济：文钱 +200"},
	2: {"preview": {"chal": 1}, "text": "下一关挑战：次数 +1"},
	3: {"preview": {"exp_pct": 20}, "text": "下一关经验：经验获取 +20%"},
	4: {"preview": {"forge": 20}, "text": "下一关黑市：锻造石 +20"},
	5: {"silver": 300, "skill_book": "玄品", "skill_book_n": 2, "text": "银两 +300 · 玄品技能书 ×2"},
	6: {"silver": 1000, "equip": 4, "forge_mat": 100, "text": "四件凡品装备 + 银两 +1000 · 锻造石 ×100"},
	7: {"silver": 1500, "shards": {"zhujue":30,"chenshi":30,"liuqingqing":30,"qingluan":30,"xiaoqier":30,"gundilong":30,"mingzhu":30}, "text": "全员角色碎片 +30 · 银两 +1500"},
	8: {"silver": 1000, "curio_shards": 30, "shards": {"zhujue":45,"chenshi":45,"liuqingqing":45,"qingluan":45,"xiaoqier":45,"gundilong":45,"mingzhu":45}, "text": "全员角色碎片 +45 · 奇物碎片 +30 · 银两 +1000"},
	9: {"silver": 300, "new_cards": 1, "shards": {"zhujue":60,"chenshi":60,"liuqingqing":60,"qingluan":60,"xiaoqier":60,"gundilong":60,"mingzhu":60}, "text": "全员角色碎片 +60 · 新卡组解锁"},
}

# 请神六位：L4 开 2 位，之后每关 +1，L8 满 6；顺序按设计固定
# 六格请神：只放未封印的六位；最强的张道陵/崔三娘/季沧海封印中，不在这条顺序里
const GOD_ORDER := ["chenshi", "liuqingqing", "qingluan", "xiaoqier", "gundilong", "mingzhu"]

const SAVE_VERSION := 3
const SAVE_PATH := "user://level_state.cfg"

static var current_level := 1
static var max_unlocked := 1
static var first_clear: Dictionary = {}
static var tutorial_done: Dictionary = {}
# 首通后给下一关的“预习”开局加成：{lv, crystal/wen/chal/god/forge}
static var preview: Dictionary = {}
static var _loaded := false

static func ensure_loaded() -> void:
	if _loaded:
		return
	if SaveFile.recover() != OK:
		push_error("未完成的首通奖励恢复失败，保留恢复记录")
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if SaveFile.read(cfg, SAVE_PATH, SaveFile.LEVEL_SCHEMA) != OK:
		return
	var raw_cur := int(cfg.get_value("levels", "current", 1))
	var raw_max := int(cfg.get_value("levels", "max", 1))
	first_clear = cfg.get_value("levels", "first_clear", {}) as Dictionary
	tutorial_done = cfg.get_value("levels", "tutorial_done", {}) as Dictionary
	preview = cfg.get_value("levels", "preview", {}) as Dictionary
	var ver := int(cfg.get_value("levels", "version", 1))
	# v2：旧存档里的教学 done 是调参/探针写进去的，清掉，保证玩家能看到强制教学
	if ver < 2:
		tutorial_done = {}
	# v3：教学关从十关缩成九关（移除原第二关）——关卡号与首通标记整体前移一位
	if ver < 3:
		if raw_cur > 2:
			raw_cur -= 1
		if raw_max > 2:
			raw_max -= 1
		var fc3: Dictionary = {}
		for k_v in first_clear.keys():
			var n3 := int(k_v)
			if n3 == 2:
				continue
			fc3[str(n3 - 1 if n3 > 2 else n3)] = first_clear[k_v]
		first_clear = fc3
		if not preview.is_empty() and int(preview.get("lv", 0)) > 2:
			preview["lv"] = int(preview["lv"]) - 1
	current_level = clampi(raw_cur, 1, LEVELS.size())
	max_unlocked = clampi(raw_max, 1, LEVELS.size())

static func save() -> void:
	_write_levels(preview)

static func _write_levels(next_preview: Dictionary, require_immediate := false) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("levels", "version", SAVE_VERSION)
	cfg.set_value("levels", "current", current_level)
	cfg.set_value("levels", "max", max_unlocked)
	cfg.set_value("levels", "first_clear", first_clear)
	cfg.set_value("levels", "tutorial_done", tutorial_done)
	cfg.set_value("levels", "preview", next_preview)
	var err := SaveFile.write(cfg, SAVE_PATH, require_immediate)
	# ERR_BUSY = 事务进行中、需要稍后提交，这是预期控制流，不是失败
	if err != OK and err != ERR_BUSY:
		push_error("存档保存失败：%s (%s)" % [SAVE_PATH, error_string(err)])
	return err

# ============================================================
# 章节（14 章）：第 1 章是现有九关教学；其余十章内容待做，
# 现阶段只用于「时空裂缝 → 系列线」的映射与难度系数。
# ============================================================
static var waves_override := 0   # >0 时覆盖 waves()（正式章节入口用，0=不覆盖）
static var chapter_run := 0      # 正在玩的正式章节号（0/1=教学九关）
static var chapter_level := 1    # 章内第几关（1..10）

const CHAPTERS := [
	{"id": 1, "name": "初入江湖", "levels": 9,  "series": "",           "life": 1.0,  "atk": 1.0},
	{"id": 2, "name": "风起云涌", "levels": 10, "series": "",           "life": 1.25, "atk": 1.15},
	{"id": 3, "name": "血雨腥风", "levels": 10, "series": "",           "life": 1.5,  "atk": 1.3},
	{"id": 4, "name": "裂界初开", "levels": 10, "series": "ip_chuanqi", "life": 1.8,  "atk": 1.45},
	{"id": 5, "name": "万界来客", "levels": 10, "series": "ip_wow",     "life": 2.1,  "atk": 1.6},
	{"id": 6, "name": "群雄逐鹿", "levels": 10, "series": "ip_xiyou",   "life": 2.5,  "atk": 1.8},
	{"id": 7, "name": "天外有天", "levels": 10, "series": "ip_sanguo",  "life": 3.0,  "atk": 2.0},
	{"id": 8, "name": "星火燎原", "levels": 10, "series": "ip_huoying", "life": 3.4,  "atk": 2.2},
	{"id": 9, "name": "斗气长歌", "levels": 10, "series": "ip_doupo",   "life": 3.9,  "atk": 2.4},
	{"id": 10, "name": "仙缘再续", "levels": 10, "series": "ip_xianjian", "life": 4.4, "atk": 2.6},
	{"id": 11, "name": "提瓦特之门", "levels": 10, "series": "ip_yuanshen", "life": 5.0, "atk": 2.8},
	{"id": 12, "name": "精灵之约", "levels": 10, "series": "ip_baokemeng", "life": 5.6, "atk": 3.1},
	{"id": 13, "name": "决斗之仪", "levels": 10, "series": "ip_youxiwang", "life": 6.3, "atk": 3.4},
	{"id": 14, "name": "奇妙冒险", "levels": 10, "series": "ip_jojo",   "life": 7.0,  "atk": 3.7},
]

# 裂缝是否开启：打通第一章（九关教学）即开启
static func crack_available() -> bool:
	ensure_loaded()
	return bool(first_clear.get(str(LEVELS.size()), false))

# 关卡落在第几章
static func chapter_of_level(level: int) -> Dictionary:
	var lv := clampi(level, 1, 999)
	var acc := 0
	for c in CHAPTERS:
		acc += int(c.get("levels", 10))
		if lv <= acc:
			return c
	return CHAPTERS[CHAPTERS.size() - 1]
static func config(level: int = -1) -> Dictionary:
	ensure_loaded()
	var lv := current_level if level < 0 else level
	return LEVELS[clampi(lv - 1, 0, LEVELS.size() - 1)] as Dictionary

static func waves(level: int = -1) -> int:
	if level < 0 and waves_override > 0:
		return waves_override
	return int(config(level).get("waves", 5))

# 九关循环用现有 16 只 Boss 的 4 阶：1-2 关一阶，3-5 二阶，6-8 三阶，9 四阶
static func tutorial_l1_done() -> bool:
	return tutorial_was_done("l1_wen") and tutorial_was_done("l1_attr") and tutorial_was_done("l1_aug") and tutorial_was_done("l1_yuhu")

static func god_count(level: int = -1) -> int:
	var lv := current_level if level < 0 else level
	if lv < 4:
		return 0
	return mini(6, 2 + (lv - 4))

static func god_ids(level: int = -1) -> Array:
	return GOD_ORDER.slice(0, god_count(level))

static func boss_tier(level: int = -1) -> int:
	var lv := current_level if level < 0 else level
	# 九关版：1-2 关一阶，3-5 二阶，6-8 三阶，9 四阶
	if lv <= 2:
		return 1
	if lv <= 5:
		return 2
	if lv <= 8:
		return 3
	return 4

static func show_button(kind: String, level: int = -1) -> bool:
	# 已知功能一律走解锁表（避免 LEVELS.show 与各处零散判断打架）
	if FEATURE_LEVEL.has(kind):
		return has_feature(kind, level)
	var sh: Dictionary = config(level).get("show", {})
	return bool(sh.get(kind, false))

# 卡池门控：id = key_tier_idx
# L1 只给基础成长卡；L2 +经济；L3 +危途；L4 家传（不走抽卡）；
# L5 全系中档；L6+ 全系高阶
static func card_allowed(id: String, level: int = -1) -> bool:
	var lv := current_level if level < 0 else level
	var parts := id.split("_")
	if parts.size() < 2:
		return false
	var key := str(parts[0])
	var tier := int(parts[1])
	if lv <= 1:
		# 第一关只放已接通的基础成长卡，避免首抽引入复杂条件
		return key in LINE_GROWTH and tier <= 1
	if key in LINE_GROWTH:
		pass
	elif key in LINE_ECON:
		if lv < 2:
			return false
		# 第二关经济线只先给灵晶/文钱；杀敌数/直接奖励留到第三关
		if lv == 2 and key in ["exp", "bounty"]:
			return false
	elif key in LINE_DANGER:
		if lv < 3:
			return false
	else:
		return false
	if lv <= 4:
		return tier <= 1
	if lv == 5:
		return tier <= 2
	return tier <= 3

static func first_reward(level: int = -1) -> Dictionary:
	var lv := clampi(current_level if level < 0 else level, 1, LEVELS.size())
	return FIRST_REWARDS.get(lv, {}) as Dictionary

static func mark_first_clear(level: int = -1) -> bool:
	ensure_loaded()
	# 九关版：越界关卡号夹到最后一关，避免写出「只有一份文件」的事务快照（会被判为损坏）
	var lv := clampi(current_level if level < 0 else level, 1, LEVELS.size())
	var key := str(lv)
	if bool(first_clear.get(key, false)):
		return false
	first_clear[key] = true
	max_unlocked = maxi(max_unlocked, mini(lv + 1, LEVELS.size()))
	var r := first_reward(lv)
	if r.has("preview"):
		preview = (r["preview"] as Dictionary).duplicate()
		preview["lv"] = mini(lv + 1, LEVELS.size())
	save()
	return true

# 进入某关时取走属于它的“预习”加成，只生效一次
static func take_preview(level: int) -> Dictionary:
	ensure_loaded()
	if preview.is_empty() or int(preview.get("lv", 0)) != level:
		return {}
	var p: Dictionary = preview.duplicate()
	if p.has("forge"):
		var ForgeData := preload("res://shared/forge_data.gd")
		if SaveFile.recover() != OK:
			return {}
		ForgeData.load_game()
		if SaveFile.begin() != OK:
			return {}
		ForgeData.ores += int(p["forge"])
		ForgeData.save_game()
		preview = {}
		save()
		if SaveFile.commit() != OK:
			push_error("开局锻造石奖励保存未完成，将在下次保存时重试")
	else:
		# 临时开局加成只能在消费记录落盘后发放，不能挂入尚未提交的事务。
		if _write_levels({}, true) != OK:
			return {}
		preview = {}
	return p

static func mark_tutorial(key: String) -> void:
	ensure_loaded()
	if tutorial_done.has(key):
		return
	tutorial_done[key] = true
	save()

static func tutorial_was_done(key: String) -> bool:
	ensure_loaded()
	return tutorial_done.has(key)
