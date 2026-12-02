extends RefCounted
# ============================================================
# shared/chapter_levels.gd —— 正式关卡数据（14 章 × 关）
#   第 1 章（1–9）沿用九关教学配置；第 2–14 章各 10 关，按公式生成：
#     波数 8/9/10/11/12/14/15/16/18/20；第 5 关精英、第 10 关章 Boss。
#   只提供数据，不改动现有战斗流程（LevelState 仍是教学关的唯一入口）。
# ============================================================
const LS := preload("res://shared/level_state.gd")

const WAVES := [8, 9, 10, 11, 12, 14, 15, 16, 18, 20]
const TUTORIAL_LEVELS := 9
const CHAPTER_LEVELS := 10

static func total_levels() -> int:
	return TUTORIAL_LEVELS + (LS.CHAPTERS.size() - 1) * CHAPTER_LEVELS

static func chapter_index(level: int) -> int:
	if level <= TUTORIAL_LEVELS:
		return 1
	return 2 + floori(float(level - TUTORIAL_LEVELS - 1) / float(CHAPTER_LEVELS))

static func level_in_chapter(level: int) -> int:
	if level <= TUTORIAL_LEVELS:
		return clampi(level, 1, TUTORIAL_LEVELS)
	return posmod(level - TUTORIAL_LEVELS - 1, CHAPTER_LEVELS) + 1

static func chapter(level: int) -> Dictionary:
	var ci := clampi(chapter_index(level), 1, LS.CHAPTERS.size())
	return LS.CHAPTERS[ci - 1]

static func waves(level: int) -> int:
	if level <= TUTORIAL_LEVELS:
		return LS.waves(level)
	return int(WAVES[level_in_chapter(level) - 1])

static func life_mul(level: int) -> float:
	return float(chapter(level).get("life", 1.0))

static func atk_mul(level: int) -> float:
	return float(chapter(level).get("atk", 1.0))

static func is_elite(level: int) -> bool:
	return level_in_chapter(level) == 5 and chapter_index(level) >= 2

static func is_boss(level: int) -> bool:
	return level_in_chapter(level) == 10 and chapter_index(level) >= 2

static func boss_tier(level: int) -> int:
	if level <= TUTORIAL_LEVELS:
		return LS.boss_tier(level)
	return boss_tier_for_chapter(chapter_index(level))

static func boss_tier_for_chapter(ci: int) -> int:
	if ci <= 3:
		return 1
	if ci <= 6:
		return 2
	if ci <= 10:
		return 3
	return 4

# 章内关难度递增：第 1 关 1.0，每关 +6% 生命 / +4% 攻击（第 10 关 1.54 / 1.36）
const HP_PER_LEVEL := 0.06
const ATK_PER_LEVEL := 0.04

static func level_hp_scale(lvl: int) -> float:
	return 1.0 + HP_PER_LEVEL * float(clampi(lvl, 1, CHAPTER_LEVELS) - 1)

static func level_atk_scale(lvl: int) -> float:
	return 1.0 + ATK_PER_LEVEL * float(clampi(lvl, 1, CHAPTER_LEVELS) - 1)

static func foe_hp_mul(ci: int, lvl: int) -> float:
	var life := float(LS.CHAPTERS[clampi(ci, 1, LS.CHAPTERS.size()) - 1].get("life", 1.0))
	return life * level_hp_scale(lvl)

static func foe_atk_mul(ci: int, lvl: int) -> float:
	var atk := float(LS.CHAPTERS[clampi(ci, 1, LS.CHAPTERS.size()) - 1].get("atk", 1.0))
	return atk * level_atk_scale(lvl)

# 材料倍率：章系数 ×1.25^(章-2)，精英 ×2，Boss ×3
static func material_mul(level: int) -> float:
	var ci := chapter_index(level)
	var base := 1.0
	if ci >= 2:
		base = pow(1.25, float(ci - 2))
	if is_elite(level):
		base *= 2.0
	elif is_boss(level):
		base *= 3.0
	return base

static func clear_rewards(ci: int, lvl: int) -> Dictionary:
	var mul := material_mul(global_level(ci, lvl))
	return {
		"shards": roundi(2.0 * mul),
		"forge_mat": roundi(2.0 * mul),
		"curio_shards": roundi(mul),
		"silver": roundi(50.0 * mul),
	}

static func global_level(ci: int, lvl: int) -> int:
	return TUTORIAL_LEVELS + (ci - 2) * CHAPTER_LEVELS + lvl if ci > 1 else lvl

static func configure_chapter_run(ci: int, lvl: int) -> void:
	LS.chapter_run = ci
	LS.chapter_level = lvl
	LS.waves_override = waves(global_level(ci, lvl))
	# 正式章节沿用教学结束后已解锁的对局功能。
	LS.current_level = LS.LEVELS.size()
