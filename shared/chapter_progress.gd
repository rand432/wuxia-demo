extends RefCounted
# ============================================================
# shared/chapter_progress.gd —— 正式章节的章内进度
#   user://chapters.cfg：{chapter_index: 已通关的最高章内关号(0..10)}
#   独立文件，不碰 level_state.cfg 的严格 schema。
# ============================================================
const SaveFile := preload("res://shared/save_file.gd")
const LS := preload("res://shared/level_state.gd")
const SAVE_PATH := "user://chapters.cfg"
const SCHEMA := {"chapters": {"cleared": {"type": TYPE_DICTIONARY, "values": TYPE_FLOAT}}}

static var cleared := {}
static var _loaded := false

static func ensure_loaded() -> Error:
	if _loaded:
		return OK
	var cfg := ConfigFile.new()
	var err := SaveFile.read(cfg, SAVE_PATH, SCHEMA)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		return err
	cleared = cfg.get_value("chapters", "cleared", {}) as Dictionary
	_loaded = true
	return OK

static func reset() -> void:
	cleared = {}
	_loaded = true

static func cleared_count(ci: int) -> int:
	ensure_loaded()
	return clampi(int(cleared.get(ci, 0)), 0, 10)

static func start_level(ci: int) -> int:
	return clampi(cleared_count(ci) + 1, 1, 10)

# 正式章通关只推进章内进度，可靠写入后才向章节入口公布。
static func mark_clear(ci: int, lvl: int) -> Error:
	var err := ensure_loaded()
	if err != OK:
		return err
	var level := clampi(lvl, 0, 10)
	if level <= cleared_count(ci):
		return OK
	var next := cleared.duplicate()
	next[ci] = level
	var cfg := ConfigFile.new()
	cfg.set_value("chapters", "cleared", next)
	err = SaveFile.write(cfg, SAVE_PATH, true)
	if err == OK:
		cleared = next
	return err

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
