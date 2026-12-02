extends RefCounted
# ============================================================
# shared/chapter_progress.gd —— 正式章节的章内进度
#   user://chapters.cfg：{chapter_index: 已通关的最高章内关号(0..10)}
#   独立文件，不碰 level_state.cfg 的严格 schema。
# ============================================================
const SaveFile := preload("res://shared/save_file.gd")
const LS := preload("res://shared/level_state.gd")
const SAVE_PATH := "user://chapters.cfg"

static var cleared := {}
static var _loaded := false

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if SaveFile.read(cfg, SAVE_PATH) != OK:
		return
	cleared = cfg.get_value("chapters", "cleared", {}) as Dictionary

static func save() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("chapters", "cleared", cleared)
	return SaveFile.write(cfg, SAVE_PATH)

static func reset() -> void:
	cleared = {}
	_loaded = true

static func cleared_count(ci: int) -> int:
	ensure_loaded()
	return clampi(int(cleared.get(ci, 0)), 0, 10)

static func start_level(ci: int) -> int:
	return clampi(cleared_count(ci) + 1, 1, 10)

# 只增不减；返回是否推进
static func mark_clear(ci: int, lvl: int) -> bool:
	ensure_loaded()
	var cur := cleared_count(ci)
	if lvl <= cur:
		return false
	cleared[ci] = clampi(lvl, 0, 10)
	save()
	return true

# 章节解锁：第 1 章常开；第 2 章起需要裂缝开启；之后需要上一章 10/10
static func chapter_unlocked(ci: int) -> bool:
	ensure_loaded()
	if ci <= 1:
		return true
	if not LS.crack_available():
		return false
	if ci == 2:
		return true
	return cleared_count(ci - 1) >= 10
