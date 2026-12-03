extends RefCounted
# ============================================================
# shared/series_progress.gd —— 系列线进度（时空裂缝）
#   独立存档 user://series.cfg，不碰 progress.cfg 的严格 schema。
#   crack_open 由章节体系打开；未打开前战斗不注入系列卡。
# ============================================================
const SaveFile := preload("res://shared/save_file.gd")
const SD := preload("res://shared/series_data.gd")
const LS := preload("res://shared/level_state.gd")
const SAVE_PATH := "user://series.cfg"
const CRACK_STARTERS := ["ip_chuanqi", "ip_baokemeng"]

static var kills := {}       # series_id -> 累计击杀（跨局不清零）
static var done := {}        # series_id -> 已完成的线章 id 数组
static var hidden := {}      # series_id -> 已获得的隐藏彩蛋卡 id
static var unlocked := {}    # series_id -> 是否激活
static var finished := {}    # series_id -> 明线是否完成（终极卡已发）
static var seen := {}        # series_id -> 系列激活演出是否播过
static var fails := {}       # series_id -> 未完成时的失败次数
static var dark := {}        # series_id -> 暗线是否开启
static var crack_open := false   # 由 LevelState.crack_available() 决定
static var crack_shown := false  # 裂缝开场演出是否已播过
static var _loaded := false

static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if SaveFile.read(cfg, SAVE_PATH) != OK:
		return
	kills = cfg.get_value("series", "kills", {}) as Dictionary
	done = cfg.get_value("series", "done", {}) as Dictionary
	hidden = cfg.get_value("series", "hidden", {}) as Dictionary
	unlocked = cfg.get_value("series", "unlocked", {}) as Dictionary
	finished = cfg.get_value("series", "finished", {}) as Dictionary
	seen = cfg.get_value("series", "seen", {}) as Dictionary
	fails = cfg.get_value("series", "fails", {}) as Dictionary
	dark = cfg.get_value("series", "dark", {}) as Dictionary
	crack_shown = bool(cfg.get_value("series", "crack_shown", false))

static func save(require_immediate := false) -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("series", "kills", kills)
	cfg.set_value("series", "done", done)
	cfg.set_value("series", "hidden", hidden)
	cfg.set_value("series", "unlocked", unlocked)
	cfg.set_value("series", "finished", finished)
	cfg.set_value("series", "seen", seen)
	cfg.set_value("series", "fails", fails)
	cfg.set_value("series", "dark", dark)
	cfg.set_value("series", "crack_shown", crack_shown)
	return SaveFile.write(cfg, SAVE_PATH, require_immediate)

static func reset() -> void:
	kills = {}
	done = {}
	hidden = {}
	unlocked = {}
	finished = {}
	seen = {}
	fails = {}
	dark = {}
	crack_open = false
	crack_shown = false
	_loaded = true

static func mark_crack_shown() -> void:
	ensure_loaded()
	crack_shown = true
	save()

static func is_unlocked(sid: String) -> bool:
	ensure_loaded()
	return bool(unlocked.get(sid, false))

static func unlock(sid: String) -> void:
	ensure_loaded()
	unlocked[sid] = true
	save()

# 进入某一章时解锁该章对应的系列线（章表 CHAPTERS[i].series）
static func unlock_for_chapter(ci: int) -> String:
	ensure_loaded()
	var idx := clampi(ci, 1, LS.CHAPTERS.size()) - 1
	var sid := str(LS.CHAPTERS[idx].get("series", ""))
	if sid != "" and not is_unlocked(sid):
		unlock(sid)
	return sid

# 通关教学章后开放两条起手线，也补齐已通九关的旧档。
static func ensure_crack_starters() -> Error:
	ensure_loaded()
	crack_open = LS.crack_available()
	if not crack_open:
		return OK
	var next_unlocked := unlocked.duplicate()
	for sid in CRACK_STARTERS:
		next_unlocked[sid] = true
	if next_unlocked == unlocked:
		return OK
	var previous := unlocked
	unlocked = next_unlocked
	var err := save(true)
	if err != OK:
		unlocked = previous
	return err

# 明线完成：发终极卡（一次）
static func is_finished(sid: String) -> bool:
	ensure_loaded()
	return bool(finished.get(sid, false))

static func grant_ultimate(sid: String) -> bool:
	ensure_loaded()
	if is_finished(sid):
		return false
	finished[sid] = true
	save()
	return true

static func is_dark(sid: String) -> bool:
	ensure_loaded()
	return bool(dark.get(sid, false))

# 系列激活演出：首次返回 true
static func mark_seen(sid: String) -> bool:
	ensure_loaded()
	if bool(seen.get(sid, false)):
		return false
	seen[sid] = true
	save()
	return true

# 未完成时失败累计；第 3 次失败开启暗线（返回是否新开启）
static func note_fail(sid: String) -> bool:
	ensure_loaded()
	if is_finished(sid) or is_dark(sid):
		return false
	var opened := _accumulate_fail(sid)
	save()
	return opened

static func _accumulate_fail(sid: String) -> bool:
	fails[sid] = int(fails.get(sid, 0)) + 1
	var opened := int(fails[sid]) >= 3
	if opened:
		dark[sid] = true
	return opened

static func series_kills(sid: String) -> int:
	ensure_loaded()
	return int(kills.get(sid, 0))

static func add_kills(sid: String, n: int) -> void:
	ensure_loaded()
	kills[sid] = int(kills.get(sid, 0)) + maxi(0, n)
	save()

# 一局的击杀、终极和彩蛋是同一份快照。失败时保留原缓存，等战斗重试。
static func commit_run(delta: Dictionary, ultimates: Dictionary, eggs: Dictionary, defeated: bool) -> Error:
	if delta.is_empty() and ultimates.is_empty() and eggs.is_empty() and not defeated:
		return OK
	ensure_loaded()
	var old_kills := kills
	var old_finished := finished
	var old_hidden := hidden
	var old_fails := fails
	var old_dark := dark
	kills = kills.duplicate()
	finished = finished.duplicate()
	hidden = hidden.duplicate(true)
	fails = fails.duplicate()
	dark = dark.duplicate()
	for sid in delta:
		kills[sid] = int(kills.get(sid, 0)) + maxi(0, int(delta[sid]))
	for sid in ultimates:
		finished[sid] = true
	for sid in eggs:
		var owned: Array = hidden.get(sid, [])
		for egg in eggs[sid]:
			if not owned.has(egg):
				owned.append(egg)
		hidden[sid] = owned
	if defeated:
		for sid in unlocked:
			if is_unlocked(sid) and not is_finished(sid) and not is_dark(sid):
				_accumulate_fail(sid)
	var err := save(true)
	if err != OK:
		kills = old_kills
		finished = old_finished
		hidden = old_hidden
		fails = old_fails
		dark = old_dark
	return err

# 当前解锁到第几个线章（1..N）
static func chapter_count(sid: String) -> int:
	ensure_loaded()
	return SD.unlocked_count(sid, series_kills(sid))

# 可进入卡池的系列卡（单机过滤 mp_only；明线/暗线炫彩不进普通池）
static func unlocked_cards(sid: String, multiplayer: bool = false) -> Array:
	ensure_loaded()
	if not is_unlocked(sid):
		return []
	var out: Array = []
	var chs := SD.chapters(sid)
	for i in mini(chapter_count(sid), chs.size()):
		var cid := str((chs[i] as Dictionary).get("card", ""))
		if cid == "":
			continue
		var c: Dictionary = SD.card(cid)
		if c.is_empty():
			continue
		if bool(c.get("mp_only", false)) and not multiplayer:
			continue
		if str(c.get("rarity", "normal")) != "normal":
			continue
		out.append(cid)
	# 明线完成：终极卡进池
	if is_finished(sid):
		var uid := str(SD.series(sid).get("ult_card", ""))
		if uid != "" and not out.has(uid) and SD.card(uid).size() > 0:
			out.append(uid)
	# 系列起手、秘传、触发和风险卡随系列解锁进池。
	for cid_m in SD.SERIES_CARDS.keys():
		var cm: Dictionary = SD.SERIES_CARDS[cid_m]
		if str(cm.get("series", "")) != sid:
			continue
		var cm_risk: Dictionary = cm.get("risk", {})
		if not (bool(cm.get("starter", false)) or bool(cm.get("no_slot", false))
				or str(cm.get("trigger", "")) != "" or not cm_risk.is_empty()):
			continue
		if bool(cm.get("mp_only", false)) and not multiplayer:
			continue
		if not out.has(str(cid_m)):
			out.append(str(cid_m))
	# 暗线开启：暗线卡进池
	if is_dark(sid):
		var did := str(SD.series(sid).get("dark_card", ""))
		if did != "" and not out.has(did) and SD.card(did).size() > 0:
			out.append(did)
	return out

static func note_hidden(sid: String, name: String) -> void:
	ensure_loaded()
	var arr: Array = hidden.get(sid, [])
	if not arr.has(name):
		arr.append(name)
	hidden[sid] = arr
	save()

# 彩蛋判定：line_n 为 0..1 的掷值；命中（<0.03）返回获得的彩蛋名，否则空串。
# 只从该线尚未获得的彩蛋里抽。战斗以每个新解锁线章为一次判定。
static func roll_hidden(sid: String, roll: float, allow_secret := false) -> String:
	var pick := pick_hidden(sid, roll, allow_secret)
	if not pick.is_empty():
		note_hidden(sid, pick)
	return pick

static func pick_hidden(sid: String, roll: float, allow_secret := false, pending: Array = []) -> String:
	ensure_loaded()
	if roll >= 0.03:
		return ""
	var pool: Array = []
	for n_v in SD.series(sid).get("hidden", []):
		var nm := str(n_v)
		if pending.has(nm) or (hidden.get(sid, []) as Array).has(nm):
			continue
		if not allow_secret and SD.egg_kind(SD.hidden_card_id(sid, nm)) == "隐藏":
			continue
		pool.append(nm)
	if pool.is_empty():
		return ""
	return str(pool[randi() % pool.size()])
