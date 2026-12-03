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
		"ult_card": "ip_cq_end", "dark_card": "ip_cq_dark",
		"hidden": ["屠龙现世", "祖玛教主", "攻沙号角"],
		"chapters": [
			{"id": "c1", "name": "新手村", "cost_kills": 60, "card": "ip_cq_c1"},
			{"id": "c2", "name": "祖玛寺庙", "cost_kills": 120, "card": "ip_cq_c2"},
			{"id": "c3", "name": "赤月峡谷", "cost_kills": 180, "card": "ip_cq_c3"},
			{"id": "c4", "name": "行会战", "cost_kills": 240, "card": "ip_cq_c4"},
			{"id": "c5", "name": "沙巴克", "cost_kills": 300, "card": "ip_cq_c5"},
		],
	},
	"ip_wow": {
		"name": "魔兽", "cover_age": "35–45", "open_chapter": 5,
		"ultimate": "巫妖王", "dark_ultimate": "大酋长·地狱咆哮",
		"ult_card": "ip_wow_end", "dark_card": "ip_wow_dark",
		"hidden": ["霜之哀伤", "你们还没准备好", "吉安娜"],
		"chapters": [
			{"id": "c1", "name": "暴风城", "cost_kills": 60, "card": "ip_wow_c1"},
			{"id": "c2", "name": "斯坦索姆", "cost_kills": 120, "card": "ip_wow_c2"},
			{"id": "c3", "name": "黑石山", "cost_kills": 180, "card": "ip_wow_c3"},
			{"id": "c4", "name": "诺森德", "cost_kills": 240, "card": "ip_wow_c4"},
			{"id": "c5", "name": "冰封王座", "cost_kills": 300, "card": "ip_wow_c5"},
		],
	},
	"ip_xiyou": {
		"name": "西游", "cover_age": "全年龄", "open_chapter": 6,
		"ultimate": "斗战胜佛", "dark_ultimate": "天命人·六根",
		"ult_card": "ip_xy_end", "dark_card": "ip_xy_dark",
		"hidden": ["石猴出世", "三打白骨精", "真假美猴王"],
		"chapters": [
			{"id": "c1", "name": "石猴出世", "cost_kills": 60, "card": "ip_xy_c1"},
			{"id": "c2", "name": "大闹天宫", "cost_kills": 120, "card": "ip_xy_c2"},
			{"id": "c3", "name": "五行山下", "cost_kills": 180, "card": "ip_xy_c3"},
			{"id": "c4", "name": "三打白骨精", "cost_kills": 240, "card": "ip_xy_c4"},
			{"id": "c5", "name": "真假美猴王", "cost_kills": 300, "card": "ip_xy_c5"},
			{"id": "c6", "name": "火焰山", "cost_kills": 360, "card": "ip_xy_c6"},
			{"id": "c7", "name": "狮驼岭", "cost_kills": 420, "card": "ip_xy_c7"},
			{"id": "c8", "name": "女儿国", "cost_kills": 480, "card": "ip_xy_c8"},
			{"id": "c9", "name": "灵山见佛", "cost_kills": 540, "card": "ip_xy_end"},
		],
		"assets": {"bgm": ["xy_main", "xy_dark"], "voices": 9, "videos": 2},
	},
	"ip_sanguo": {
		"name": "三国", "cover_age": "全年龄", "open_chapter": 7,
		"ultimate": "一统·武圣", "dark_ultimate": "白门楼",
		"ult_card": "ip_sg_end", "dark_card": "ip_sg_dark",
		"hidden": ["桃园结义", "长坂坡", "我从未见过如此厚颜无耻之人"],
		"chapters": [
			{"id": "c1", "name": "桃园结义", "cost_kills": 60, "card": "ip_sg_c1"},
			{"id": "c2", "name": "虎牢关", "cost_kills": 120, "card": "ip_sg_c2"},
			{"id": "c3", "name": "长坂坡", "cost_kills": 180, "card": "ip_sg_c3"},
			{"id": "c4", "name": "赤壁", "cost_kills": 240, "card": "ip_sg_c4"},
			{"id": "c5", "name": "五丈原", "cost_kills": 300, "card": "ip_sg_c5"},
		],
	},
	"ip_huoying": {
		"name": "火影", "cover_age": "18–30", "open_chapter": 8,
		"ultimate": "六道·火影", "dark_ultimate": "晓·月之眼",
		"ult_card": "ip_hy_end", "dark_card": "ip_hy_dark",
		"hidden": ["佩恩来袭", "中忍考试", "终结之谷"],
		"chapters": [
			{"id": "c1", "name": "木叶村", "cost_kills": 60, "card": "ip_hy_c1"},
			{"id": "c2", "name": "中忍考试", "cost_kills": 120, "card": "ip_hy_c2"},
			{"id": "c3", "name": "终结之谷", "cost_kills": 180, "card": "ip_hy_c3"},
			{"id": "c4", "name": "佩恩来袭", "cost_kills": 240, "card": "ip_hy_c4"},
			{"id": "c5", "name": "忍界大战", "cost_kills": 300, "card": "ip_hy_c5"},
			{"id": "c6", "name": "终末之谷", "cost_kills": 360, "card": "ip_hy_c6"},
		],
	},
	"ip_doupo": {
		"name": "斗破", "cover_age": "20–32", "open_chapter": 9,
		"ultimate": "斗帝", "dark_ultimate": "异火焚身",
		"ult_card": "ip_dp_end", "dark_card": "ip_dp_dark",
		"hidden": ["三年之约", "药老", "陨落心炎"],
		"chapters": [
			{"id": "c1", "name": "乌坦城", "cost_kills": 60, "card": "ip_dp_c1"},
			{"id": "c2", "name": "三年之约", "cost_kills": 120, "card": "ip_dp_c2"},
			{"id": "c3", "name": "异火榜", "cost_kills": 180, "card": "ip_dp_c3"},
			{"id": "c4", "name": "迦南学院", "cost_kills": 240, "card": "ip_dp_c4"},
			{"id": "c5", "name": "斗帝之路", "cost_kills": 300, "card": "ip_dp_c5"},
		],
	},
	"ip_xianjian": {
		"name": "仙剑", "cover_age": "28–40", "open_chapter": 10,
		"ultimate": "剑仙·蜀山", "dark_ultimate": "拜月教主",
		"ult_card": "ip_xj_end", "dark_card": "ip_xj_dark",
		"hidden": ["酒剑仙", "蝶恋", "灵蛇杖"],
		"chapters": [
			{"id": "c1", "name": "余杭镇", "cost_kills": 60, "card": "ip_xj_c1"},
			{"id": "c2", "name": "锁妖塔", "cost_kills": 120, "card": "ip_xj_c2"},
			{"id": "c3", "name": "女娲遗迹", "cost_kills": 180, "card": "ip_xj_c3"},
			{"id": "c4", "name": "拜月教", "cost_kills": 240, "card": "ip_xj_c4"},
			{"id": "c5", "name": "蝶恋", "cost_kills": 300, "card": "ip_xj_c5"},
		],
	},
	"ip_yuanshen": {
		"name": "原神", "cover_age": "15–25", "open_chapter": 11,
		"ultimate": "旅行者·七元素", "dark_ultimate": "深渊",
		"ult_card": "ip_ys_end", "dark_card": "ip_ys_dark",
		"hidden": ["钟离·契约", "雷电将军", "风神"],
		"chapters": [
			{"id": "c1", "name": "蒙德", "cost_kills": 60, "card": "ip_ys_c1"},
			{"id": "c2", "name": "璃月", "cost_kills": 120, "card": "ip_ys_c2"},
			{"id": "c3", "name": "稻妻", "cost_kills": 180, "card": "ip_ys_c3"},
			{"id": "c4", "name": "须弥", "cost_kills": 240, "card": "ip_ys_c4"},
			{"id": "c5", "name": "枫丹", "cost_kills": 300, "card": "ip_ys_c5"},
			{"id": "c6", "name": "纳塔", "cost_kills": 360, "card": "ip_ys_c6"},
		],
	},
	"ip_baokemeng": {
		"name": "宝可梦", "cover_age": "12–30", "open_chapter": 12,
		"ultimate": "冠军", "dark_ultimate": "超梦计划",
		"ult_card": "ip_bk_end", "dark_card": "ip_bk_dark",
		"hidden": ["超梦", "三圣鸟", "御三家"],
		"chapters": [
			{"id": "c1", "name": "真新镇", "cost_kills": 60, "card": "ip_bk_c1"},
			{"id": "c2", "name": "道馆", "cost_kills": 120, "card": "ip_bk_c2"},
			{"id": "c3", "name": "四大天王", "cost_kills": 180, "card": "ip_bk_c3"},
			{"id": "c4", "name": "冠军之路", "cost_kills": 240, "card": "ip_bk_c4"},
			{"id": "c5", "name": "神兽", "cost_kills": 300, "card": "ip_bk_c5"},
		],
	},
	"ip_youxiwang": {
		"name": "游戏王", "cover_age": "15–35", "open_chapter": 13,
		"ultimate": "决斗王", "dark_ultimate": "三幻神·艾克佐迪亚",
		"ult_card": "ip_yx_end", "dark_card": "ip_yx_dark",
		"hidden": ["青眼白龙", "黑魔导", "三幻神召唤词"],
		"chapters": [
			{"id": "c1", "name": "决斗王国", "cost_kills": 60, "card": "ip_yx_c1"},
			{"id": "c2", "name": "战斗城市", "cost_kills": 120, "card": "ip_yx_c2"},
			{"id": "c3", "name": "决斗都市", "cost_kills": 180, "card": "ip_yx_c3"},
			{"id": "c4", "name": "千年积木", "cost_kills": 240, "card": "ip_yx_c4"},
			{"id": "c5", "name": "终局决斗", "cost_kills": 300, "card": "ip_yx_c5"},
		],
	},
	"ip_jojo": {
		"name": "JOJO", "cover_age": "15–40", "open_chapter": 14,
		"ultimate": "黄金体验镇魂曲", "dark_ultimate": "DIO·世界",
		"ult_card": "ip_jj_end", "dark_card": "ip_jj_dark",
		"hidden": ["石鬼面", "卡兹", "白金之星·时停", "杀手皇后", "镇魂曲", "天堂制造"],
		"chapters": [
			{"id": "p1", "name": "幻影血脉", "cost_kills": 60, "card": "ip_jj_p1"},
			{"id": "p2", "name": "战斗潮流", "cost_kills": 120, "card": "ip_jj_p2"},
			{"id": "p3", "name": "星尘斗士", "cost_kills": 180, "card": "ip_jj_p3"},
			{"id": "p4", "name": "不灭钻石", "cost_kills": 240, "card": "ip_jj_p4"},
			{"id": "p5", "name": "黄金之风", "cost_kills": 300, "card": "ip_jj_p5"},
			{"id": "p6", "name": "石之海", "cost_kills": 360, "card": "ip_jj_c6"},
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
	"ip_xy_h1": {"name": "石猴出世", "series": "ip_xiyou", "rarity": "hidden", "egg": "常驻", "own_key": "atk", "own_val": 8, "own_text": "攻击 +8（石猴出世）", "mech": "stone_birth", "video": "xy_h1"},
	"ip_xy_h2": {"name": "三打白骨精", "series": "ip_xiyou", "rarity": "hidden", "egg": "常驻", "own_key": "atk", "own_val": 15, "own_text": "攻击 +15（三打）", "mech": "triple_hit", "voice": "xy_h2"},
	"ip_xy_h3": {"name": "真假美猴王", "series": "ip_xiyou", "rarity": "hidden", "egg": "隐藏", "own_key": "atk", "own_val": 18, "own_text": "攻击 +18（真假分身）", "mech": "clone_guard", "video": "xy_h3"},
	"ip_xy_t1": {"name": "定海神针", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "every_sec", "trigger_val": 20, "own_text": "每 20 秒攻击 +2"},
	"ip_xy_t2": {"name": "蟠桃", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 6, "trigger": "every_wave", "own_text": "每波开始气血 +6"},
	"ip_cq_t1": {"name": "攻沙号令", "series": "ip_chuanqi", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "on_kill", "trigger_val": 30, "own_text": "每 30 杀攻击 +2"},
	"ip_wow_t1": {"name": "圣光术", "series": "ip_wow", "rarity": "normal", "own_key": "hp", "own_val": 5, "trigger": "every_sec", "trigger_val": 12, "own_text": "每 12 秒气血 +5"},
	"ip_wow_k1": {"name": "霜之哀伤的代价", "series": "ip_wow", "rarity": "normal", "own_key": "atk", "own_val": 8, "risk": {"self_hp_pct": 8}, "own_text": "攻击 +8，扣 8% 血"},
	"ip_sg_t1": {"name": "八卦阵", "series": "ip_sanguo", "rarity": "normal", "own_key": "hp", "own_val": 8, "trigger": "every_wave", "own_text": "每波开始气血 +8"},
	"ip_sg_k1": {"name": "险中求", "series": "ip_sanguo", "rarity": "normal", "own_key": "gold_pct", "own_val": 8, "risk": {"enemy_add_pct": 20}, "own_text": "文钱 +8%，怪物 ×1.2"},
	"ip_dp_t1": {"name": "异火淬体", "series": "ip_doupo", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "every_sec", "trigger_val": 30, "own_text": "每 30 秒攻击 +2"},
	"ip_dp_k1": {"name": "焚身", "series": "ip_doupo", "rarity": "normal", "own_key": "atk", "own_val": 10, "risk": {"self_hp_pct": 12}, "own_text": "攻击 +10，扣 12% 血"},
	"ip_xj_t1": {"name": "酒神咒", "series": "ip_xianjian", "rarity": "normal", "own_key": "mp", "own_val": 10, "trigger": "every_wave", "own_text": "每波开始内力 +10"},
	"ip_ys_t1": {"name": "元素共鸣", "series": "ip_yuanshen", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "every_wave", "own_text": "每波开始攻击 +2"},
	"ip_bk_t1": {"name": "精灵球", "series": "ip_baokemeng", "rarity": "normal", "own_key": "crystal_flat", "own_val": 1, "trigger": "on_kill", "trigger_val": 10, "own_text": "每 10 杀灵晶 +1"},
	"ip_yx_t1": {"name": "抽卡命运", "series": "ip_youxiwang", "rarity": "normal", "own_key": "crystal_flat", "own_val": 2, "trigger": "every_sec", "trigger_val": 25, "own_text": "每 25 秒灵晶 +2"},
	"ip_jj_t1": {"name": "波纹呼吸", "series": "ip_jojo", "rarity": "normal", "own_key": "hp", "own_val": 2, "trigger": "every_sec", "trigger_val": 10, "own_text": "每 10 秒气血 +2"},
	"ip_jj_t2": {"name": "时停", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 6, "trigger": "delayed", "trigger_val": 60, "own_text": "60 秒后攻击 +6"},
	"ip_jj_k1": {"name": "石鬼面的诱惑", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 5, "risk": {"self_hp_pct": 15}, "own_text": "攻击 +5，扣 15% 血"},
	"ip_xy_hero1": {"name": "孙悟空", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 5, "own_text": "攻击 +5（齐天大圣）"},
	"ip_sg_hero1": {"name": "关羽", "series": "ip_sanguo", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（武圣）"},
	"ip_sg_hero2": {"name": "吕布", "series": "ip_sanguo", "rarity": "normal", "own_key": "atk", "own_val": 7, "risk": {"enemy_add_pct": 10}, "own_text": "攻击 +7，怪物 ×1.1"},
	"ip_xj_hero1": {"name": "李逍遥", "series": "ip_xianjian", "rarity": "normal", "own_key": "atk", "own_val": 5, "own_text": "攻击 +5（御剑少年）"},
	"ip_xy_hero2": {"name": "唐僧", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 20, "own_text": "气血 +20（金蝉子）"},
	"ip_xy_hero3": {"name": "猪八戒", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 15, "own_text": "气血 +15（天蓬元帅）"},
	"ip_xy_hero4": {"name": "白骨精", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 4, "risk": {"self_hp_pct": 6}, "own_text": "攻击 +4，扣 6% 血（三变）"},
	"ip_sg_hero3": {"name": "诸葛亮", "series": "ip_sanguo", "rarity": "normal", "own_key": "mp", "own_val": 20, "own_text": "内力 +20（卧龙）"},
	"ip_sg_hero4": {"name": "赵云", "series": "ip_sanguo", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（常山赵子龙）"},
	"ip_xj_hero2": {"name": "赵灵儿", "series": "ip_xianjian", "rarity": "normal", "own_key": "hp", "own_val": 18, "own_text": "气血 +18（女娲后人）"},
	"ip_xj_hero3": {"name": "林月如", "series": "ip_xianjian", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（林家堡）"},
	"ip_hy_hero1": {"name": "漩涡鸣人", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（螺旋丸）"},
	"ip_hy_hero2": {"name": "宇智波佐助", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（千鸟）"},
	"ip_hy_hero3": {"name": "佩恩", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 8, "risk": {"self_hp_pct": 8}, "own_text": "攻击 +8，扣 8% 血（神罗天征）"},
	"ip_wow_hero1": {"name": "阿尔萨斯", "series": "ip_wow", "rarity": "normal", "own_key": "atk", "own_val": 7, "risk": {"self_hp_pct": 6}, "own_text": "攻击 +7，扣 6% 血（霜之哀伤）"},
	"ip_wow_hero2": {"name": "伊利丹", "series": "ip_wow", "rarity": "normal", "own_key": "atk", "own_val": 8, "own_text": "攻击 +8（双刃）"},
	"ip_wow_hero3": {"name": "吉安娜", "series": "ip_wow", "rarity": "normal", "own_key": "mp", "own_val": 25, "own_text": "内力 +25（大法师）"},
	"ip_dp_hero1": {"name": "萧炎", "series": "ip_doupo", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（异火）"},
	"ip_dp_hero2": {"name": "药老", "series": "ip_doupo", "rarity": "normal", "own_key": "hp", "own_val": 20, "own_text": "气血 +20（药老庇护）"},
	"ip_ys_hero1": {"name": "钟离", "series": "ip_yuanshen", "rarity": "normal", "own_key": "hp", "own_val": 25, "own_text": "气血 +25（岩王帝君）"},
	"ip_ys_hero2": {"name": "雷电将军", "series": "ip_yuanshen", "rarity": "normal", "own_key": "atk", "own_val": 8, "own_text": "攻击 +8（雷霆）"},
	"ip_ys_hero3": {"name": "温迪", "series": "ip_yuanshen", "rarity": "normal", "own_key": "mp", "own_val": 25, "own_text": "内力 +25（风神）"},
	"ip_cq_hero1": {"name": "传奇战士", "series": "ip_chuanqi", "rarity": "normal", "own_key": "atk", "own_val": 5, "own_text": "攻击 +5（烈火剑法）"},
	"ip_bk_hero1": {"name": "小智", "series": "ip_baokemeng", "rarity": "normal", "own_key": "hp", "own_val": 15, "own_text": "气血 +15（训练师）"},
	"ip_bk_hero2": {"name": "皮卡丘", "series": "ip_baokemeng", "rarity": "normal", "starter": true, "own_key": "atk", "own_val": 6, "own_text": "攻击 +6", "series_hint": "普攻协战·两波进化"},
	"ip_yx_hero1": {"name": "武藤游戏", "series": "ip_youxiwang", "rarity": "normal", "own_key": "mp", "own_val": 20, "own_text": "内力 +20（决斗王）"},
	"ip_yx_hero2": {"name": "海马濑人", "series": "ip_youxiwang", "rarity": "normal", "own_key": "atk", "own_val": 7, "own_text": "攻击 +7（青眼白龙）"},
	"ip_jj_hero1": {"name": "空条承太郎", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 8, "own_text": "攻击 +8（白金之星）"},
	"ip_jj_hero2": {"name": "乔鲁诺", "series": "ip_jojo", "rarity": "normal", "own_key": "hp", "own_val": 20, "own_text": "气血 +20（黄金体验）"},
	"ip_jj_hero3": {"name": "空条徐伦", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（石之自由）"},
	"ip_cq_hero2": {"name": "传奇法师", "series": "ip_chuanqi", "rarity": "normal", "own_key": "mp", "own_val": 25, "own_text": "内力 +25（雷电术）"},
	"ip_cq_hero3": {"name": "传奇道士", "series": "ip_chuanqi", "rarity": "normal", "own_key": "hp", "own_val": 20, "own_text": "气血 +20（治愈术）"},
	"ip_xy_hero5": {"name": "菩提祖师", "series": "ip_xiyou", "rarity": "normal", "own_key": "mp", "own_val": 20, "own_text": "内力 +20（三星洞）"},
	"ip_sg_hero5": {"name": "刘备", "series": "ip_sanguo", "rarity": "normal", "own_key": "hp", "own_val": 20, "own_text": "气血 +20（仁德）"},
	"ip_sg_hero6": {"name": "张飞", "series": "ip_sanguo", "rarity": "normal", "own_key": "atk", "own_val": 7, "own_text": "攻击 +7（燕人张翼德）"},
	"ip_xj_hero4": {"name": "酒剑仙", "series": "ip_xianjian", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（御剑乘风）"},
	"ip_xj_hero5": {"name": "拜月教主", "series": "ip_xianjian", "rarity": "normal", "own_key": "atk", "own_val": 9, "risk": {"self_hp_pct": 10}, "own_text": "攻击 +9，扣 10% 血（拜月）"},
	"ip_hy_hero4": {"name": "卡卡西", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（雷切）"},
	"ip_hy_hero5": {"name": "宇智波鼬", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 7, "own_text": "攻击 +7（天照）"},
	"ip_dp_hero3": {"name": "美杜莎", "series": "ip_doupo", "rarity": "normal", "own_key": "atk", "own_val": 7, "own_text": "攻击 +7（蛇人族女王）"},
	"ip_ys_hero4": {"name": "派蒙", "series": "ip_yuanshen", "rarity": "normal", "own_key": "hp", "own_val": 15, "own_text": "气血 +15（应急食品）"},
	"ip_yx_hero3": {"name": "城之内克也", "series": "ip_youxiwang", "rarity": "normal", "own_key": "hp", "own_val": 15, "own_text": "气血 +15（真红眼）"},
	"ip_xy_e1": {"name": "大闹天宫", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 3, "trigger": "on_kill", "trigger_val": 25, "own_text": "每 25 杀攻击 +3（大闹天宫）"},
	"ip_xy_e2": {"name": "三打白骨精", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "every_sec", "trigger_val": 20, "own_text": "每 20 秒攻击 +2（三打）"},
	"ip_sg_e1": {"name": "桃园结义", "series": "ip_sanguo", "rarity": "normal", "own_key": "hp", "own_val": 10, "trigger": "every_wave", "own_text": "每波开始气血 +10（结义）"},
	"ip_sg_e2": {"name": "长坂坡", "series": "ip_sanguo", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "on_kill", "trigger_val": 30, "own_text": "每 30 杀攻击 +2（七进七出）"},
	"ip_xj_e1": {"name": "蝶恋", "series": "ip_xianjian", "rarity": "normal", "own_key": "hp", "own_val": 8, "trigger": "every_wave", "own_text": "每波开始气血 +8（蝶恋）"},
	"ip_hy_e1": {"name": "佩恩来袭", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 8, "trigger": "delayed", "trigger_val": 30, "own_text": "30 秒后攻击 +8（神罗天征）"},
	"ip_wow_e1": {"name": "斯坦索姆", "series": "ip_wow", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "on_kill", "trigger_val": 20, "own_text": "每 20 杀攻击 +2（屠城）"},
	"ip_dp_e1": {"name": "三年之约", "series": "ip_doupo", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "every_wave", "own_text": "每波开始攻击 +2（三年之约）"},
	"ip_ys_e1": {"name": "璃月请仙", "series": "ip_yuanshen", "rarity": "normal", "own_key": "hp", "own_val": 8, "trigger": "every_wave", "own_text": "每波开始气血 +8（请仙）"},
	"ip_bk_e1": {"name": "四大天王", "series": "ip_baokemeng", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "every_wave", "own_text": "每波开始攻击 +2（天王战）"},
	"ip_yx_e1": {"name": "三幻神降临", "series": "ip_youxiwang", "rarity": "normal", "own_key": "atk", "own_val": 10, "trigger": "delayed", "trigger_val": 40, "own_text": "40 秒后攻击 +10（三幻神）"},
	"ip_jj_e1": {"name": "时停", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 8, "trigger": "delayed", "trigger_val": 45, "own_text": "45 秒后攻击 +8（时间停止）"},
	"ip_cq_e1": {"name": "沙巴克攻城", "series": "ip_chuanqi", "rarity": "normal", "own_key": "atk", "own_val": 3, "trigger": "on_kill", "trigger_val": 30, "own_text": "每 30 杀攻击 +3（攻城）"},
	"ip_wow_hero4": {"name": "萨尔", "series": "ip_wow", "rarity": "normal", "own_key": "hp", "own_val": 20, "own_text": "气血 +20（大酋长）"},
	"ip_wow_hero5": {"name": "希尔瓦娜斯", "series": "ip_wow", "rarity": "normal", "own_key": "atk", "own_val": 7, "own_text": "攻击 +7（女妖之王）"},
	"ip_bk_hero3": {"name": "大木博士", "series": "ip_baokemeng", "rarity": "normal", "own_key": "mp", "own_val": 20, "own_text": "内力 +20（研究）"},
	"ip_bk_hero4": {"name": "小霞", "series": "ip_baokemeng", "rarity": "normal", "own_key": "hp", "own_val": 15, "own_text": "气血 +15（水系）"},
	"ip_yx_hero4": {"name": "孔雀舞", "series": "ip_youxiwang", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（神鹰女郎）"},
	"ip_yx_hero5": {"name": "贝卡斯", "series": "ip_youxiwang", "rarity": "normal", "own_key": "mp", "own_val": 25, "own_text": "内力 +25（千年眼）"},
	"ip_jj_hero4": {"name": "乔瑟夫", "series": "ip_jojo", "rarity": "normal", "own_key": "hp", "own_val": 20, "own_text": "气血 +20（隐者之紫）"},
	"ip_jj_hero5": {"name": "花京院", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 7, "own_text": "攻击 +7（法皇之绿）"},
	"ip_xy_e3": {"name": "真假美猴王", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "on_kill", "trigger_val": 20, "own_text": "每 20 杀攻击 +2（真假难辨）"},
	"ip_xy_e4": {"name": "火焰山", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 6, "trigger": "every_wave", "own_text": "每波开始气血 +6（芭蕉扇）"},
	"ip_xy_e5": {"name": "女儿国", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 4, "trigger": "every_sec", "trigger_val": 25, "own_text": "每 25 秒气血 +4（子母河）"},
	"ip_xy_e6": {"name": "灵山见佛", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 8, "trigger": "delayed", "trigger_val": 45, "own_text": "45 秒后攻击 +8（成佛）"},
	"ip_xy_hero6": {"name": "沙悟净", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 18, "own_text": "气血 +18（卷帘大将）"},
	"ip_xy_hero7": {"name": "白龙马", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 4, "own_text": "攻击 +4（西海龙马）"},
	"ip_xy_hero8": {"name": "观音菩萨", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 8, "trigger": "every_wave", "own_text": "每波气血 +8（净瓶甘露）"},
	"ip_xy_hero9": {"name": "如来佛祖", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 10, "own_text": "攻击 +10（五指山）"},
	"ip_xy_hero10": {"name": "玉皇大帝", "series": "ip_xiyou", "rarity": "normal", "own_key": "mp", "own_val": 25, "own_text": "内力 +25（天庭）"},
	"ip_xy_hero11": {"name": "牛魔王", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 8, "risk": {"enemy_add_pct": 10}, "own_text": "攻击 +8，怪物 ×1.1（平天大圣）"},
	"ip_xy_hero12": {"name": "铁扇公主", "series": "ip_xiyou", "rarity": "normal", "own_key": "crystal_pct", "own_val": 8, "own_text": "灵晶 +8%（芭蕉扇）"},
	"ip_xy_hero13": {"name": "红孩儿", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 6, "risk": {"self_hp_pct": 5}, "own_text": "攻击 +6，扣 5% 血（三昧真火）"},
	"ip_xy_e7": {"name": "大闹蟠桃会", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 3, "trigger": "on_kill", "trigger_val": 30, "own_text": "每 30 杀攻击 +3（蟠桃会）"},
	"ip_xy_e8": {"name": "偷吃人参果", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 10, "trigger": "every_wave", "own_text": "每波气血 +10（人参果）"},
	"ip_xy_e9": {"name": "三借芭蕉扇", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "every_sec", "trigger_val": 20, "own_text": "每 20 秒攻击 +2（三借）"},
	"ip_xy_e10": {"name": "黑风山盗袈裟", "series": "ip_xiyou", "rarity": "normal", "own_key": "gold_pct", "own_val": 8, "risk": {"enemy_add_pct": 15}, "own_text": "文钱 +8%，怪物 ×1.15（盗袈裟）"},
	"ip_xy_e11": {"name": "四圣试禅心", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 5, "trigger": "every_sec", "trigger_val": 25, "own_text": "每 25 秒气血 +5（试禅心）"},
	"ip_xy_e12": {"name": "盘丝洞", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 1, "trigger": "on_kill", "trigger_val": 15, "own_text": "每 15 杀攻击 +1（盘丝洞）"},
	"ip_xy_e13": {"name": "小雷音寺", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 9, "trigger": "delayed", "trigger_val": 40, "own_text": "40 秒后攻击 +9（黄眉）"},
	"ip_xy_e14": {"name": "灵山受封", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 12, "trigger": "delayed", "trigger_val": 60, "own_text": "60 秒后攻击 +12（受封）"},
	"ip_xy_t3": {"name": "三根救命毫毛", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 3, "trigger": "every_sec", "trigger_val": 30, "own_text": "每 30 秒攻击 +3（救命毫毛）"},
	"ip_xy_r3": {"name": "净瓶甘露", "series": "ip_xiyou", "rarity": "normal", "own_key": "crystal_pct", "own_val": 6, "trigger": "every_wave", "own_text": "每波灵晶 +6%（甘露）"},
	"ip_xy_r4": {"name": "人参果", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 8, "trigger": "every_wave", "own_text": "每波气血 +8（人参果）"},
	"ip_xy_k3": {"name": "妖风", "series": "ip_xiyou", "rarity": "normal", "own_key": "gold_pct", "own_val": 6, "risk": {"enemy_add_pct": 20}, "own_text": "文钱 +6%，怪物 ×1.2（妖风）"},
	"ip_xy_k4": {"name": "紧箍咒·头痛", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 8, "risk": {"self_hp_pct": 6}, "own_text": "攻击 +8，扣 6% 血（紧箍）"},
	"ip_xy_m4": {"name": "筋斗云·瞬移", "series": "ip_xiyou", "rarity": "normal", "no_slot": true, "own_key": "atk", "own_val": 2, "own_text": "攻击 +2"},
	"ip_xy_m5": {"name": "变化术", "series": "ip_xiyou", "rarity": "normal", "no_slot": true, "own_key": "hp", "own_val": 10, "own_text": "气血 +10"},
	"ip_xy_m6": {"name": "分身法", "series": "ip_xiyou", "rarity": "normal", "no_slot": true, "own_key": "atk", "own_val": 3, "own_text": "攻击 +3"},
	"ip_xy_hero14": {"name": "金角大王", "series": "ip_xiyou", "rarity": "normal", "own_key": "mp", "own_val": 20, "own_text": "内力 +20（紫金红葫芦）"},
	"ip_xy_hero15": {"name": "银角大王", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 6, "own_text": "攻击 +6（羊脂玉净瓶）"},
	"ip_xy_hero16": {"name": "黄风怪", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 7, "risk": {"enemy_add_pct": 10}, "own_text": "攻击 +7，怪物 ×1.1（三昧神风）"},
	"ip_xy_hero17": {"name": "蝎子精", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 8, "risk": {"self_hp_pct": 6}, "own_text": "攻击 +8，扣 6% 血（倒马毒）"},
	"ip_xy_hero18": {"name": "玉兔精", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 15, "own_text": "气血 +15（捣药杵）"},
	"ip_xy_hero19": {"name": "九头虫", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 7, "own_text": "攻击 +7（九头）"},
	"ip_xy_hero20": {"name": "黄眉大王", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 9, "own_text": "攻击 +9（人种袋）"},
	"ip_xy_hero21": {"name": "大鹏金翅雕", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 10, "risk": {"enemy_add_pct": 15}, "own_text": "攻击 +10，怪物 ×1.15（狮驼）"},
	"ip_xy_e15": {"name": "高老庄收八戒", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 8, "trigger": "every_wave", "own_text": "每波气血 +8（高老庄）"},
	"ip_xy_e16": {"name": "流沙河收沙僧", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 5, "trigger": "every_sec", "trigger_val": 25, "own_text": "每 25 秒气血 +5（流沙河）"},
	"ip_xy_e17": {"name": "白虎岭", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 2, "trigger": "on_kill", "trigger_val": 20, "own_text": "每 20 杀攻击 +2（白虎岭）"},
	"ip_xy_e18": {"name": "火云洞", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 3, "trigger": "every_sec", "trigger_val": 15, "own_text": "每 15 秒攻击 +3（三昧火）"},
	"ip_xy_e19": {"name": "通天河", "series": "ip_xiyou", "rarity": "normal", "own_key": "crystal_pct", "own_val": 6, "trigger": "every_wave", "own_text": "每波灵晶 +6%（通天河）"},
	"ip_xy_e20": {"name": "金兜山", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 6, "risk": {"self_hp_pct": 5}, "own_text": "攻击 +6，扣 5% 血（金刚琢）"},
	"ip_xy_e21": {"name": "比丘国", "series": "ip_xiyou", "rarity": "normal", "own_key": "gold_pct", "own_val": 8, "own_text": "文钱 +8%（小儿心）"},
	"ip_xy_e22": {"name": "无底洞", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 4, "trigger": "every_sec", "trigger_val": 30, "own_text": "每 30 秒攻击 +4（无底洞）"},
	"ip_xy_e23": {"name": "灭法国", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 1, "trigger": "on_kill", "trigger_val": 25, "own_text": "每 25 杀攻击 +1（灭法国）"},
	"ip_xy_e24": {"name": "凤仙郡", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 6, "trigger": "every_wave", "own_text": "每波气血 +6（求雨）"},
	"ip_xy_e25": {"name": "玉华州", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 5, "own_text": "攻击 +5（授艺）"},
	"ip_xy_e26": {"name": "天竺国", "series": "ip_xiyou", "rarity": "normal", "own_key": "crystal_pct", "own_val": 8, "own_text": "灵晶 +8%（天竺）"},
	"ip_xy_k1": {"name": "血祭", "series": "ip_xiyou", "rarity": "normal", "own_key": "atk", "own_val": 6, "risk": {"self_hp_pct": 10}, "own_text": "攻击 +6，立即扣 10% 血"},
	"ip_xy_k2": {"name": "引怪铃", "series": "ip_xiyou", "rarity": "normal", "own_key": "gold_pct", "own_val": 6, "risk": {"enemy_add_pct": 20}, "own_text": "文钱 +6%，每波多刷 20% 怪"},
	"ip_hy_k1": {"name": "逆境", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 3, "trigger": "condition", "cond": {"hp_below": 0.5}, "own_text": "血量低于 50% 时攻击 +3"},
	"ip_xy_r1": {"name": "蟠桃园", "series": "ip_xiyou", "rarity": "normal", "own_key": "crystal_flat", "own_val": 1, "trigger": "every_wave", "own_text": "每波开始 +1 灵晶"},
	"ip_xy_r2": {"name": "紧箍咒·定身", "series": "ip_xiyou", "rarity": "normal", "own_key": "hp", "own_val": 5, "trigger": "every_sec", "trigger_val": 15, "own_text": "每 15 秒气血 +5"},
	"ip_hy_r1": {"name": "查克拉提炼", "series": "ip_huoying", "rarity": "normal", "own_key": "atk", "own_val": 1, "trigger": "on_kill", "trigger_val": 20, "own_text": "每 20 杀攻击 +1"},
	"ip_cq_r1": {"name": "爆装", "series": "ip_chuanqi", "rarity": "normal", "own_key": "gold_pct", "own_val": 1, "trigger": "on_kill", "trigger_val": 15, "own_text": "每 15 杀文钱 +1%"},
	"ip_xy_m1": {"name": "三星洞学艺", "series": "ip_xiyou", "rarity": "normal", "no_slot": true, "own_key": "atk", "own_val": 2, "own_text": "攻击 +2"},
	"ip_xy_m2": {"name": "铜头铁臂", "series": "ip_xiyou", "rarity": "normal", "no_slot": true, "own_key": "hp", "own_val": 15, "own_text": "气血 +15"},
	"ip_xy_m3": {"name": "七十二变", "series": "ip_xiyou", "rarity": "normal", "no_slot": true, "own_key": "hp", "own_val": 20, "own_text": "气血 +20"},
	"ip_xy_mp1": {"name": "紧箍咒·定心", "series": "ip_xiyou", "rarity": "normal", "mp_only": true, "aura": true},
	"ip_xy_mp2": {"name": "齐天大圣令", "series": "ip_xiyou", "rarity": "normal", "mp_only": true, "aura": true},
	"ip_xy_mp3": {"name": "七十二变·替身", "series": "ip_xiyou", "rarity": "normal", "mp_only": true, "aura": true},
	"ip_jj_dio1": {"name": "迪奥·拳脚", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 3, "own_text": "攻击 +3（拳脚）"},
	"ip_jj_dio2": {"name": "迪奥·石鬼面", "series": "ip_jojo", "rarity": "normal", "own_key": "hp", "own_val": 15, "own_text": "气血 +15（吸血鬼）"},
	"ip_jj_dio3": {"name": "迪奥·木大木大", "series": "ip_jojo", "rarity": "normal", "own_key": "atk", "own_val": 9, "own_text": "攻击 +9（替身连打）"},
	"ip_jj_dio4": {"name": "迪奥·时停", "series": "ip_jojo", "rarity": "line_end", "own_key": "atk", "own_val": 12, "own_text": "攻击 +12（时间停止）"},
	"ip_jj_h7": {"name": "天堂迪奥", "series": "ip_jojo", "rarity": "hidden", "own_key": "atk", "own_val": 12, "own_text": "攻击 +12（天堂之眼：改写现实）"},
	"ip_jj_p1": {"name": "石鬼面", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p1"},
	"ip_jj_p2": {"name": "波纹", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p2"},
	"ip_jj_p3": {"name": "白金之星", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p3"},
	"ip_jj_p4": {"name": "疯狂钻石", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p4"},
	"ip_jj_p5": {"name": "黄金体验", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p5"},
	"ip_jj_c6": {"name": "石之自由", "series": "ip_jojo", "rarity": "normal", "voice": "jj_p6"},
	"ip_jj_dark": {"name": "DIO·世界", "series": "ip_jojo", "rarity": "line_end"},
	"ip_jj_end": {"name": "黄金体验镇魂曲", "series": "ip_jojo", "rarity": "line_end"},
	"ip_cq_c1": {"name": "行会令", "series": "ip_chuanqi", "rarity": "normal", "starter": true, "voice": "cq_c1", "own_key": "atk", "own_val": 3, "own_text": "攻+3 · 赏金", "series_hint": "击倒标记怪领奖"},
	"ip_cq_c2": {"name": "祖玛卫士", "series": "ip_chuanqi", "rarity": "normal", "voice": "cq_c2"},
	"ip_cq_c3": {"name": "赤月恶魔", "series": "ip_chuanqi", "rarity": "normal", "voice": "cq_c3"},
	"ip_cq_c4": {"name": "攻城锤", "series": "ip_chuanqi", "rarity": "normal", "voice": "cq_c4"},
	"ip_cq_c5": {"name": "屠龙", "series": "ip_chuanqi", "rarity": "normal", "voice": "cq_c5"},
	"ip_cq_end": {"name": "沙巴克城主", "series": "ip_chuanqi", "rarity": "line_end"},
	"ip_cq_dark": {"name": "赤月·散人", "series": "ip_chuanqi", "rarity": "line_end"},
	"ip_wow_c1": {"name": "兽人步兵", "series": "ip_wow", "rarity": "normal", "voice": "wow_c1"},
	"ip_wow_c2": {"name": "暴风城卫兵", "series": "ip_wow", "rarity": "normal", "voice": "wow_c2"},
	"ip_wow_c3": {"name": "狮鹫骑士", "series": "ip_wow", "rarity": "normal", "voice": "wow_c3"},
	"ip_wow_c4": {"name": "冰霜巨龙", "series": "ip_wow", "rarity": "normal", "voice": "wow_c4"},
	"ip_wow_c5": {"name": "霜之哀伤", "series": "ip_wow", "rarity": "normal", "voice": "wow_c5"},
	"ip_wow_end": {"name": "巫妖王", "series": "ip_wow", "rarity": "line_end"},
	"ip_wow_dark": {"name": "大酋长·地狱咆哮", "series": "ip_wow", "rarity": "line_end"},
	"ip_sg_c1": {"name": "草船借箭", "series": "ip_sanguo", "rarity": "normal", "voice": "sg_c1"},
	"ip_sg_c2": {"name": "方天画戟", "series": "ip_sanguo", "rarity": "normal", "voice": "sg_c2"},
	"ip_sg_c3": {"name": "赤兔", "series": "ip_sanguo", "rarity": "normal", "voice": "sg_c3"},
	"ip_sg_c4": {"name": "空城计", "series": "ip_sanguo", "rarity": "normal", "voice": "sg_c4"},
	"ip_sg_c5": {"name": "青龙偃月刀", "series": "ip_sanguo", "rarity": "normal", "voice": "sg_c5"},
	"ip_sg_end": {"name": "一统·武圣", "series": "ip_sanguo", "rarity": "line_end"},
	"ip_sg_dark": {"name": "白门楼", "series": "ip_sanguo", "rarity": "line_end"},
	"ip_hy_c1": {"name": "影分身", "series": "ip_huoying", "rarity": "normal", "voice": "hy_c1"},
	"ip_hy_c2": {"name": "千鸟", "series": "ip_huoying", "rarity": "normal", "voice": "hy_c2"},
	"ip_hy_c3": {"name": "螺旋丸", "series": "ip_huoying", "rarity": "normal", "voice": "hy_c3"},
	"ip_hy_c4": {"name": "须佐能乎", "series": "ip_huoying", "rarity": "normal", "voice": "hy_c4"},
	"ip_hy_c5": {"name": "九尾", "series": "ip_huoying", "rarity": "normal", "voice": "hy_c5"},
	"ip_hy_c6": {"name": "尸鬼封尽", "series": "ip_huoying", "rarity": "normal", "voice": "hy_c6"},
	"ip_hy_end": {"name": "六道·火影", "series": "ip_huoying", "rarity": "line_end"},
	"ip_hy_dark": {"name": "晓·月之眼", "series": "ip_huoying", "rarity": "line_end"},
	"ip_dp_c1": {"name": "八极崩", "series": "ip_doupo", "rarity": "normal", "voice": "dp_c1"},
	"ip_dp_c2": {"name": "药老", "series": "ip_doupo", "rarity": "normal", "voice": "dp_c2"},
	"ip_dp_c3": {"name": "陨落心炎", "series": "ip_doupo", "rarity": "normal", "voice": "dp_c3"},
	"ip_dp_c4": {"name": "佛怒火莲", "series": "ip_doupo", "rarity": "normal", "voice": "dp_c4"},
	"ip_dp_c5": {"name": "斗气化翼", "series": "ip_doupo", "rarity": "normal", "voice": "dp_c5"},
	"ip_dp_end": {"name": "斗帝", "series": "ip_doupo", "rarity": "line_end"},
	"ip_dp_dark": {"name": "异火焚身", "series": "ip_doupo", "rarity": "line_end"},
	"ip_xj_c1": {"name": "御剑术", "series": "ip_xianjian", "rarity": "normal", "voice": "xj_c1"},
	"ip_xj_c2": {"name": "酒神", "series": "ip_xianjian", "rarity": "normal", "voice": "xj_c2"},
	"ip_xj_c3": {"name": "五灵轮", "series": "ip_xianjian", "rarity": "normal", "voice": "xj_c3"},
	"ip_xj_c4": {"name": "灵蛇杖", "series": "ip_xianjian", "rarity": "normal", "voice": "xj_c4"},
	"ip_xj_c5": {"name": "女娲血", "series": "ip_xianjian", "rarity": "normal", "voice": "xj_c5"},
	"ip_xj_end": {"name": "剑仙·蜀山", "series": "ip_xianjian", "rarity": "line_end"},
	"ip_xj_dark": {"name": "拜月教主", "series": "ip_xianjian", "rarity": "line_end"},
	"ip_ys_c1": {"name": "风之翼", "series": "ip_yuanshen", "rarity": "normal", "voice": "ys_c1"},
	"ip_ys_c2": {"name": "岩脊", "series": "ip_yuanshen", "rarity": "normal", "voice": "ys_c2"},
	"ip_ys_c3": {"name": "雷罚恶曜", "series": "ip_yuanshen", "rarity": "normal", "voice": "ys_c3"},
	"ip_ys_c4": {"name": "深渊咏者", "series": "ip_yuanshen", "rarity": "normal", "voice": "ys_c4"},
	"ip_ys_c5": {"name": "七天神像", "series": "ip_yuanshen", "rarity": "normal", "voice": "ys_c5"},
	"ip_ys_c6": {"name": "尘世之锁", "series": "ip_yuanshen", "rarity": "normal", "voice": "ys_c6"},
	"ip_ys_end": {"name": "旅行者·七元素", "series": "ip_yuanshen", "rarity": "line_end"},
	"ip_ys_dark": {"name": "深渊", "series": "ip_yuanshen", "rarity": "line_end"},
	"ip_bk_c1": {"name": "精灵球", "series": "ip_baokemeng", "rarity": "normal", "voice": "bk_c1"},
	"ip_bk_c2": {"name": "十万伏特", "series": "ip_baokemeng", "rarity": "normal", "voice": "bk_c2"},
	"ip_bk_c3": {"name": "喷射火焰", "series": "ip_baokemeng", "rarity": "normal", "voice": "bk_c3"},
	"ip_bk_c4": {"name": "进化石", "series": "ip_baokemeng", "rarity": "normal", "voice": "bk_c4"},
	"ip_bk_c5": {"name": "超梦", "series": "ip_baokemeng", "rarity": "normal", "voice": "bk_c5"},
	"ip_bk_end": {"name": "冠军", "series": "ip_baokemeng", "rarity": "line_end"},
	"ip_bk_dark": {"name": "超梦计划", "series": "ip_baokemeng", "rarity": "line_end"},
	"ip_yx_c1": {"name": "抽卡", "series": "ip_youxiwang", "rarity": "normal", "voice": "yx_c1"},
	"ip_yx_c2": {"name": "青眼白龙", "series": "ip_youxiwang", "rarity": "normal", "voice": "yx_c2"},
	"ip_yx_c3": {"name": "黑魔导", "series": "ip_youxiwang", "rarity": "normal", "voice": "yx_c3"},
	"ip_yx_c4": {"name": "死者苏生", "series": "ip_youxiwang", "rarity": "normal", "voice": "yx_c4"},
	"ip_yx_c5": {"name": "三幻神", "series": "ip_youxiwang", "rarity": "normal", "voice": "yx_c5"},
	"ip_yx_end": {"name": "决斗王·法老", "series": "ip_youxiwang", "rarity": "line_end"},
	"ip_yx_dark": {"name": "三幻神·艾克佐迪亚", "series": "ip_youxiwang", "rarity": "line_end"},
	"ip_cq_h1": {"name": "屠龙现世", "series": "ip_chuanqi", "rarity": "hidden"},
	"ip_cq_h2": {"name": "祖玛教主", "series": "ip_chuanqi", "rarity": "hidden"},
	"ip_cq_h3": {"name": "攻沙号角", "series": "ip_chuanqi", "rarity": "hidden"},
	"ip_wow_h1": {"name": "霜之哀伤", "series": "ip_wow", "rarity": "hidden"},
	"ip_wow_h2": {"name": "你们还没准备好", "series": "ip_wow", "rarity": "hidden"},
	"ip_wow_h3": {"name": "吉安娜", "series": "ip_wow", "rarity": "hidden"},
	"ip_sg_h1": {"name": "桃园结义", "series": "ip_sanguo", "rarity": "hidden"},
	"ip_sg_h2": {"name": "长坂坡", "series": "ip_sanguo", "rarity": "hidden"},
	"ip_sg_h3": {"name": "我从未见过有如此厚颜无耻之人", "series": "ip_sanguo", "rarity": "hidden"},
	"ip_hy_h1": {"name": "佩恩来袭", "series": "ip_huoying", "rarity": "hidden"},
	"ip_hy_h2": {"name": "中忍考试", "series": "ip_huoying", "rarity": "hidden"},
	"ip_hy_h3": {"name": "终结之谷", "series": "ip_huoying", "rarity": "hidden"},
	"ip_dp_h1": {"name": "三年之约", "series": "ip_doupo", "rarity": "hidden"},
	"ip_dp_h2": {"name": "药老", "series": "ip_doupo", "rarity": "hidden"},
	"ip_dp_h3": {"name": "陨落心炎", "series": "ip_doupo", "rarity": "hidden"},
	"ip_xj_h1": {"name": "酒剑仙", "series": "ip_xianjian", "rarity": "hidden"},
	"ip_xj_h2": {"name": "蝶恋", "series": "ip_xianjian", "rarity": "hidden"},
	"ip_xj_h3": {"name": "灵蛇杖", "series": "ip_xianjian", "rarity": "hidden"},
	"ip_ys_h1": {"name": "钟离·契约", "series": "ip_yuanshen", "rarity": "hidden"},
	"ip_ys_h2": {"name": "雷电将军", "series": "ip_yuanshen", "rarity": "hidden"},
	"ip_ys_h3": {"name": "风神", "series": "ip_yuanshen", "rarity": "hidden"},
	"ip_bk_h1": {"name": "超梦", "series": "ip_baokemeng", "rarity": "hidden"},
	"ip_bk_h2": {"name": "三圣鸟", "series": "ip_baokemeng", "rarity": "hidden"},
	"ip_bk_h3": {"name": "御三家", "series": "ip_baokemeng", "rarity": "hidden"},
	"ip_yx_h1": {"name": "青眼白龙", "series": "ip_youxiwang", "rarity": "hidden"},
	"ip_yx_h2": {"name": "黑魔导", "series": "ip_youxiwang", "rarity": "hidden"},
	"ip_yx_h3": {"name": "三幻神召唤词", "series": "ip_youxiwang", "rarity": "hidden"},
	"ip_jj_h1": {"name": "石鬼面", "series": "ip_jojo", "rarity": "hidden"},
	"ip_jj_h2": {"name": "卡兹", "series": "ip_jojo", "rarity": "hidden"},
	"ip_jj_h3": {"name": "白金之星·时停", "series": "ip_jojo", "rarity": "hidden"},
	"ip_jj_h4": {"name": "杀手皇后", "series": "ip_jojo", "rarity": "hidden"},
	"ip_jj_h5": {"name": "镇魂曲", "series": "ip_jojo", "rarity": "hidden"},
	"ip_jj_h6": {"name": "天堂制造", "series": "ip_jojo", "rarity": "hidden"},
}

# ---------------- 稀有度（R / SR / SSR / UR / EX）----------------
const S_HEROES := [
	"ip_xy_hero1", "ip_xy_hero4",
	"ip_sg_hero1", "ip_sg_hero2", "ip_sg_hero3", "ip_sg_hero4",
	"ip_xj_hero1", "ip_xj_hero2", "ip_xj_hero3",
	"ip_hy_hero1", "ip_hy_hero2", "ip_hy_hero3",
	"ip_wow_hero1", "ip_wow_hero2", "ip_wow_hero3",
	"ip_dp_hero1",
	"ip_ys_hero1", "ip_ys_hero2",
	"ip_bk_hero1", "ip_bk_hero2",
	"ip_yx_hero1", "ip_yx_hero2",
	"ip_jj_hero1", "ip_jj_hero2", "ip_jj_hero3",
]
const S_EVENTS := [
	"ip_xy_e1", "ip_xy_e2", "ip_sg_e1", "ip_sg_e2",
	"ip_hy_e1", "ip_wow_e1", "ip_jj_e1", "ip_yx_e1",
]
const RARITY_COLORS := {"R": "#9a9a9a", "SR": "#4a86c8", "SSR": "#9a5ad0", "SP": "#d08a2a", "EX": "#d03a3a"}

static func rarity_label(cid: String) -> String:
	var c: Dictionary = SERIES_CARDS.get(cid, {})
	if c.is_empty():
		return "R"
	var id := str(cid)
	var rar := str(c.get("rarity", "normal"))
	if _has_suffix(id, "_mp") or rar == "":
		return "R"
	if rar == "line_end":
		return "SP"
	if _has_suffix(id, "_h"):
		var n := _suffix_num(id)
		if str(c.get("mech", "")) != "" or n >= 3:
			return "EX"
		return "SR"
	if _has_suffix(id, "_hero"):
		return "SSR" if S_HEROES.has(id) else "SR"
	if _has_suffix(id, "_e"):
		return "SSR" if S_EVENTS.has(id) else "SR"
	if _has_suffix(id, "_m"):
		return "SR"
	if _has_suffix(id, "_t") or _has_suffix(id, "_r") or _has_suffix(id, "_k"):
		return "R"
	var n2 := _suffix_num(id)
	if n2 >= 7:
		return "SSR"
	if n2 >= 4:
		return "SR"
	return "R"

static func rarity_color(label: String) -> Color:
	return Color(RARITY_COLORS.get(label, "#9a9a9a"))

# 判断 id 是否以 "_x" 这种“下划线+字母”结尾（x 后面允许跟数字）
static func _has_suffix(id: String, tail: String) -> bool:
	var pos := id.rfind(tail)
	if pos < 0:
		return false
	var rest := id.substr(pos + tail.length())
	if rest == "":
		return true
	return rest.is_valid_int()

static func _suffix_num(id: String) -> int:
	var pos := id.rfind("_")
	if pos < 0:
		return 0
	var s := id.substr(pos + 1)
	var i := 0
	while i < s.length() and not s.substr(i).is_valid_int():
		i += 1
	return int(s.substr(i)) if s.substr(i).is_valid_int() else 0

static func series_ids() -> Array:
	return SERIES.keys()

static func series(id: String) -> Dictionary:
	return SERIES.get(id, {})

static func card(id: String) -> Dictionary:
	return SERIES_CARDS.get(id, {})

# 素材路径约定：assets/series/<线id>/<voice_id>.ogg（语音）、main.ogg（BGM）、crack.ogg（裂缝）
static func voice_path(sid: String, voice_id: String) -> String:
	return "res://assets/series/%s/%s.ogg" % [sid, voice_id]

static func bgm_path(sid: String) -> String:
	return "res://assets/series/%s/main.ogg" % sid

static func video_path(sid: String, vid: String) -> String:
	return "res://assets/series/%s/video/%s.ogv" % [sid, vid]

# 彩蛋类型：常驻（随机可遇）/ 隐藏（需走完线或开暗线后才进池）
static func egg_kind(cid: String) -> String:
	var c := card(cid)
	if c.is_empty() or str(c.get("rarity", "")) != "hidden":
		return ""
	var e := str(c.get("egg", ""))
	if e != "":
		return e
	return "隐藏" if _suffix_num(cid) >= 3 else "常驻"

# 彩蛋名 → 彩蛋卡 id（找不到返回空）
static func hidden_card_id(sid: String, hidden_name: String) -> String:
	for cid_v in SERIES_CARDS.keys():
		var c: Dictionary = SERIES_CARDS[cid_v]
		if str(c.get("series", "")) == sid and str(c.get("rarity", "")) == "hidden" and str(c.get("name", "")) == hidden_name:
			return str(cid_v)
	return ""

static func cracks_path() -> String:
	return "res://assets/series/crack.ogg"

static func chapters(id: String) -> Array:
	return SERIES.get(id, {}).get("chapters", [])

# 生成 battle_ui 卡表可用的条目（系列卡形状与普通卡一致）
const CARD_QUALITY := 4
const TRIGGER_CARD_ART := "res://assets/gen/cards/card_sword.png"
const RISK_CARD_ART := "res://assets/gen/cards/card_wolf.png"

# 卡面：assets/series/<线id>/art/<卡id>.png|jpg（有就用，没有留空走默认卡框）
static func card_art(id: String) -> String:
	var c := card(id)
	if c.is_empty():
		return ""
	var sid := str(c.get("series", ""))
	var base := "res://assets/series/%s/art/%s" % [sid, id]
	for ext in [".png", ".jpg"]:
		if ResourceLoader.exists(base + ext):
			return base + ext
	return ""

static func card_entry(id: String) -> Dictionary:
	var c := card(id)
	if c.is_empty():
		return {}
	var sid := str(c.get("series", ""))
	var s: Dictionary = SERIES.get(sid, {})
	var rar := str(c.get("rarity", "normal"))
	# 品质梯度：线章 1–3 低 / 4–6 中 / 7–9 高；彩蛋前 2 张普通、其余真隐藏；明/暗线最高
	var cidx := 0
	for i in range(id.length() - 1, -1, -1):
		var ch := id[i]
		if ch >= "0" and ch <= "9":
			cidx = int(ch) + cidx * 10
		else:
			break
	var own_key := "atk"
	var own_val := 3
	var own_text := "攻击 +3"
	if rar == "line_end":
		own_key = "atk"
		own_val = 12
		own_text = "攻击 +12（炫彩）"
	elif rar == "hidden":
		if cidx <= 2:
			own_key = "gold_pct"
			own_val = 5
			own_text = "文钱 +5%（彩蛋）"
		else:
			own_key = "atk"
			own_val = 6
			own_text = "攻击 +6（隐藏彩蛋）"
	else:
		if cidx >= 7:
			own_val = 9
			own_text = "攻击 +9（高阶）"
		elif cidx >= 4:
			own_val = 5
			own_text = "攻击 +5（中阶）"
	if c.has("own_key"):
		own_key = str(c["own_key"])
		own_val = int(c.get("own_val", 0))
		own_text = str(c.get("own_text", own_text))
	var trigger := str(c.get("trigger", ""))
	var risk: Dictionary = c.get("risk", {})
	var art := card_art(id)
	var no_slot := bool(c.get("no_slot", false))
	var card_type := "免占格" if no_slot else "系列卡"
	if not risk.is_empty():
		card_type = "风险卡"
		if art.is_empty():
			art = RISK_CARD_ART
	elif not trigger.is_empty():
		card_type = "触发卡"
		if art.is_empty():
			art = TRIGGER_CARD_ART
	elif no_slot and art.is_empty():
		art = "res://assets/gen/cards/card_wind.png"
	return {
		"id": id, "name": str(c.get("name", "")), "quality": CARD_QUALITY,
		"no_slot": no_slot,
		"trigger": trigger, "trigger_val": float(c.get("trigger_val", 0.0)),
		"cond": c.get("cond", {}), "risk": risk,
		"series": sid, "label": str(s.get("name", "")),
		"series_caption": "%s · %s" % [card_type, rarity_label(id)],
		"series_hint": str(c.get("series_hint", "领取即吞噬" if no_slot else s.get("name", ""))),
		"tier": -1, "idx": 0, "own_key": own_key, "own_val": own_val,
		"own_text": own_text, "set_id": "", "set_size": 0,
		"combo_name": "", "combo_text": "",
		"combo_key": "", "combo_val": 0, "entry": true, "unlock_ids": [], "art": art,
		"rarity": str(c.get("rarity", "normal")), "mp_only": bool(c.get("mp_only", false)),
		"mech": str(c.get("mech", "")),
	}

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
