extends SceneTree
# 局外进阶/技能升级的扣费与回滚（银两版：局外货币与锻造共用 forge.cfg 的 silver）

const GS := preload("res://shared/game_state.gd")
const FD := preload("res://shared/forge_data.gd")
const FILES := ["user://progress.cfg", "user://forge.cfg"]
var _backup := {}

func _snapshot() -> void:
	for f in FILES:
		if FileAccess.file_exists(f):
			_backup[f] = FileAccess.get_file_as_bytes(f)

func _restore() -> void:
	for f in FILES:
		if _backup.has(f):
			var fp := FileAccess.open(f, FileAccess.WRITE)
			if fp != null:
				fp.store_buffer(_backup[f])
				fp.close()
		elif FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))

func _set_silver(n: int) -> void:
	FD.load_game()
	FD.silver = n
	FD.save_game()

func _silver() -> int:
	FD.load_game()
	return int(FD.silver)

func _fail(msg: String) -> void:
	_restore()
	push_error("AUDIT FAIL: " + msg)
	quit(1)

func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").ends_with("wuxia-regression"):
		push_error("此测试必须使用隔离项目")
		quit(2)
		return
	_snapshot()
	GS.ensure_loaded()
	# 1) 满星不能进阶：银两与碎片都不该被扣
	GS.stars["hero"] = 5
	GS.shards["hero"] = 180
	_set_silver(1500)
	if GS.advance_role("hero"):
		_fail("满星仍然进阶成功"); return
	if int(GS.shards["hero"]) != 180 or _silver() != 1500:
		_fail("满星失败却扣了资源"); return
	# 2) 4 星 → 5 星：扣 60 碎片 + 500 银两
	GS.stars["hero"] = 4
	if not GS.advance_role("hero"):
		_fail("4 星进阶失败"); return
	if int(GS.stars["hero"]) != 5 or int(GS.shards["hero"]) != 120 or _silver() != 1000:
		_fail("进阶扣费不对（期望 60 碎片 + 500 银两）"); return
	# 3) 满星再进阶：不动
	if GS.advance_role("hero"):
		_fail("满星二次进阶成功"); return
	if int(GS.shards["hero"]) != 120 or _silver() != 1000:
		_fail("满星二次进阶扣了资源"); return
	# 4) 技能升级：1 本书 + 200 银两
	GS.skill_books = {"玄品": 2}
	GS.skill_lv = {}
	if not GS.upgrade_skill("skill", "玄品"):
		_fail("技能升级失败"); return
	if int(GS.skill_lv.get("skill", 0)) != 1 or int(GS.skill_books["玄品"]) != 1 or _silver() != 800:
		_fail("技能升级扣费不对（期望 1 书 + 200 银两）"); return
	# 5) 银两不足：进阶失败且不扣碎片
	GS.stars["hero"] = 3
	GS.shards["hero"] = 200
	_set_silver(100)
	if GS.advance_role("hero"):
		_fail("银两不足仍进阶成功"); return
	if int(GS.stars["hero"]) != 3 or int(GS.shards["hero"]) != 200 or _silver() != 100:
		_fail("银两不足却扣了碎片"); return
	# 6) 技能书不足：不扣银两
	GS.skill_books = {"玄品": 0}
	if GS.upgrade_skill("skill", "玄品"):
		_fail("技能书不足仍升级成功"); return
	if _silver() != 100:
		_fail("技能书不足却扣了银两"); return
	_restore()
	print("PASS: 进阶/技能升级只扣一次（碎片 + 银两），资源不足时不扣费")
	quit()
