extends RefCounted
# ============================================================
# shared/series_data.gd —— 系列线数据（时空裂缝）
#   加一条线 = 只改这个文件：SERIES 里加一项，SERIES_CARDS 里补卡。
#   约定：
#     chapters[].cost_kills 为「累计击杀阈值」，只涨不清零（跨局累计）。
#     rarity: normal / line_end（明线炫彩）/ hidden（隐藏彩蛋）
#     mp_only = 联机专属（单机不进池、不写存档）
#     aura = 全体效果（联机生效；单机保留字段）
# ============================================================

const SERIES := {
	"ip_chuanqi": {
		"name": "传奇", "cover_age": "35–45", "open_chapter": 4,
		"ultimate": "沙巴克城主", "dark_ultimate": "赤月·散人",
		"hidden": ["屠龙现世", "祖玛教主", "攻沙号角"],
		"chapters": [],
	},
	"ip_wow": {
		"name": "魔兽", "cover_age": "35–45", "open_chapter": 5,
		"ultimate": "巫妖王", "dark_ultimate": "大酋长·地狱咆哮",
		"hidden": ["霜之哀伤", "你们还没准备好", "吉安娜"],
		"chapters": [],
	},
	"ip_xiyou": {
		"name": "西游", "cover_age": "全年龄", "open_chapter": 6,
		"ultimate": "斗战胜佛", "dark_ultimate": "天命人·六根",
		"hidden": ["石猴出世", "三打白骨精", "真假美猴王"],
		"chapters": [
			{"id": "c1", "name": "石猴出世", "cost_kills": 60, "card": "ip_xy_c1"},
			{"id": "c2", "name": "大闹天宫", "cost_kills": 140, "card": "ip_xy_c2"},
			{"id": "c3", "name": "五行山下", "cost_kills": 240, "card": "ip_xy_c3"},
			{"id": "c4", "name": "三打白骨精", "cost_kills": 360, "card": "ip_xy_c4"},
			{"id": "c5", "name": "真假美猴王", "cost_kills": 500, "card": "ip_xy_c5"},
			{"id": "c6", "name": "火焰山", "cost_kills": 660, "card": "ip_xy_c6"},
			{"id": "c7", "name": "狮驼岭", "cost_kills": 840, "card": "ip_xy_c7"},
			{"id": "c8", "name": "女儿国", "cost_kills": 1040, "card": "ip_xy_c8"},
			{"id": "c9", "name": "灵山见佛", "cost_kills": 1280, "card": "ip_xy_end"},
		],
		"assets": {"bgm": ["xy_main", "xy_dark"], "voices": 9, "videos": 2},
	},
	"ip_sanguo": {
		"name": "三国", "cover_age": "全年龄", "open_chapter": 7,
		"ultimate": "一统·武圣", "dark_ultimate": "白门楼",
		"hidden": ["桃园结义", "长坂坡", "我从未见过如此厚颜无耻之人"],
		"chapters": [],
	},
	"ip_huoying": {
		"name": "火影", "cover_age": "18–30", "open_chapter": 8,
		"ultimate": "六道·火影", "dark_ultimate": "晓·月之眼",
		"hidden": ["佩恩来袭", "中忍考试", "终结之谷"],
		"chapters": [],
	},
	"ip_doupo": {
		"name": "斗破", "cover_age": "20–32", "open_chapter": 9,
		"ultimate": "斗帝", "dark_ultimate": "异火焚身",
		"hidden": ["三年之约", "药老", "陨落心炎"],
		"chapters": [],
	},
	"ip_xianjian": {
		"name": "仙剑", "cover_age": "28–40", "open_chapter": 10,
		"ultimate": "剑仙·蜀山", "dark_ultimate": "拜月教主",
		"hidden": ["酒剑仙", "蝶恋", "灵蛇杖"],
		"chapters": [],
	},
	"ip_yuanshen": {
		"name": "原神", "cover_age": "15–25", "open_chapter": 11,
		"ultimate": "旅行者·七元素", "dark_ultimate": "深渊",
		"hidden": ["钟离·契约", "雷电将军", "风神"],
		"chapters": [],
	},
	"ip_baokemeng": {
		"name": "宝可梦", "cover_age": "12–30", "open_chapter": 12,
		"ultimate": "冠军", "dark_ultimate": "超梦计划",
		"hidden": ["超梦", "三圣鸟", "御三家"],
		"chapters": [],
	},
	"ip_youxiwang": {
		"name": "游戏王", "cover_age": "15–35", "open_chapter": 13,
		"ultimate": "决斗王", "dark_ultimate": "三幻神·艾克佐迪亚",
		"hidden": ["青眼白龙", "黑魔导", "三幻神召唤词"],
		"chapters": [],
	},
	"ip_jojo": {
		"name": "JOJO", "cover_age": "15–40", "open_chapter": 14,
		"ultimate": "黄金体验镇魂曲", "dark_ultimate": "DIO·世界",
		"hidden": ["石鬼面", "卡兹", "白金之星·时停", "杀手皇后", "镇魂曲", "天堂制造"],
		"chapters": [
			{"id": "p1", "name": "幻影血脉", "cost_kills": 60, "card": "ip_jj_p1"},
			{"id": "p2", "name": "战斗潮流", "cost_kills": 160, "card": "ip_jj_p2"},
			{"id": "p3", "name": "星尘斗士", "cost_kills": 300, "card": "ip_jj_p3"},
			{"id": "p4", "name": "不灭钻石", "cost_kills": 480, "card": "ip_jj_p4"},
			{"id": "p5", "name": "黄金之风", "cost_kills": 700, "card": "ip_jj_p5"},
			{"id": "p6", "name": "石之海", "cost_kills": 960, "card": "ip_jj_end"},
		],
		"unlock_order": ["p1", "p3", "p2", "p4", "p5", "p6"],
		"assets": {"bgm": ["jj_main", "jj_dark"], "voices": 12, "videos": 6},
	},
}

const SERIES_CARDS := {
	"ip_xy_c1": {"name": "如意金箍棒", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c1"},
	"ip_xy_c2": {"name": "筋斗云", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c2"},
	"ip_xy_c3": {"name": "紧箍咒", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c3"},
	"ip_xy_c4": {"name": "火眼金睛", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c4"},
	"ip_xy_c5": {"name": "六耳猕猴", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c5"},
	"ip_xy_c6": {"name": "芭蕉扇", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c6"},
	"ip_xy_c7": {"name": "狮驼三魔", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c7"},
	"ip_xy_c8": {"name": "子母河水", "series": "ip_xiyou", "rarity": "normal", "voice": "xy_c8"},
	"ip_xy_end": {"name": "斗战胜佛", "series": "ip_xiyou", "rarity": "line_end", "voice": "xy_end"},
	"ip_xy_dark": {"name": "天命人·六根", "series": "ip_xiyou", "rarity": "line_end"},
	"ip_xy_h1": {"name": "石猴出世", "series": "ip_xiyou", "rarity": "hidden", "video": "xy_h1"},
	"ip_xy_h2": {"name": "三打白骨精", "series": "ip_xiyou", "rarity": "hidden", "voice": "xy_h2"},
	"ip_xy_h3": {"name": "真假美猴王", "series": "ip_xiyou", "rarity": "hidden", "video": "xy_h3"},
	"ip_xy_mp1": {"name": "紧箍咒·定心", "series": "ip_xiyou", "rarity": "normal", "mp_only": true, "aura": true},
	"ip_xy_mp2": {"name": "齐天大圣令", "series": "ip_xiyou", "rarity": "normal", "mp_only": true, "aura": true},
	"ip_xy_mp3": {"name": "七十二变·替身", "series": "ip_xiyou", "rarity": "normal", "mp_only": true, "aura": true},
	"ip_jj_p1": {"name": "石鬼面", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p1"},
	"ip_jj_p2": {"name": "波纹", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p2"},
	"ip_jj_p3": {"name": "白金之星", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p3"},
	"ip_jj_p4": {"name": "疯狂钻石", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p4"},
	"ip_jj_p5": {"name": "黄金体验", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p5"},
	"ip_jj_end": {"name": "石之自由", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p6"},
	"ip_jj_dark": {"name": "DIO·世界", "series": "ip_jojo", "rarity": "line_end"},
}

static func series_ids() -> Array:
	return SERIES.keys()

static func series(id: String) -> Dictionary:
	return SERIES.get(id, {})

static func card(id: String) -> Dictionary:
	return SERIES_CARDS.get(id, {})

static func chapters(id: String) -> Array:
	return SERIES.get(id, {}).get("chapters", [])

# 某局可放进卡池的卡（单机过滤 mp_only）
static func poolable(series_id: String, multiplayer: bool = false) -> Array:
	var out: Array = []
	for cid_v in SERIES_CARDS.keys():
		var c: Dictionary = SERIES_CARDS[cid_v]
		if str(c.get("series", "")) != series_id:
			continue
		if bool(c.get("mp_only", false)) and not multiplayer:
			continue
		out.append(str(cid_v))
	return out

# 累计击杀 → 已解锁线章数
static func unlocked_count(series_id: String, total_kills: int) -> int:
	var n := 0
	for ch in chapters(series_id):
		if total_kills >= int(ch.get("cost_kills", 0)):
			n += 1
	return n
