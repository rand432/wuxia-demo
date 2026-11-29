extends SceneTree
const DIR := "user://audit_reward_save/"
const Iso := preload("res://tools/test_isolation.gd")
const SELF := "res://tools/audit_reward_save.gd"

func _journal_script(directory: String) -> GDScript:
	var script := GDScript.new()
	script.source_code = FileAccess.get_file_as_string("res://shared/save_file.gd").replace("user://", directory)
	assert(script.reload() == OK)
	return script

func _snapshot(schema: Dictionary) -> ConfigFile:
	var cfg := ConfigFile.new()
	for section in schema:
		for key in schema[section]:
			var spec = schema[section][key]
			var kind: int = spec["type"] if spec is Dictionary else spec
			match kind:
				TYPE_DICTIONARY: cfg.set_value(section, key, {})
				TYPE_ARRAY: cfg.set_value(section, key, [])
				TYPE_BOOL: cfg.set_value(section, key, false)
				TYPE_STRING: cfg.set_value(section, key, "审查")
				TYPE_FLOAT: cfg.set_value(section, key, 0)
	return cfg

func _initialize() -> void:
	var error := Iso.verify()
	if not error.is_empty():
		push_error(error)
		quit(2)
		return
	_run.call_deferred()

func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("--reward-save-child="):
			continue
		var parts := argument.get_slice("=", 1).split(":")
		if parts.size() != 2 or not parts[1].is_valid_int() or int(parts[1]) <= 0 or parts[0] not in ["interrupt", "recover"]:
			quit(2)
			return
		_run_child(parts[0], _crash_dir(int(parts[1])))
		return
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(DIR))
	var script := _journal_script(DIR)
	var progress := _snapshot(script.REWARD_SCHEMAS[DIR + "progress.cfg"])
	var levels := _snapshot(script.REWARD_SCHEMAS[DIR + "level_state.cfg"])
	progress.set_value("progress", "coins", {"wen": 300})
	levels.set_value("levels", "first_clear", {"6": true})
	assert(script.begin() == OK)
	assert(script.write(progress, DIR + "progress.cfg") == OK)
	assert(script.write(levels, DIR + "level_state.cfg") == OK)
	# 阻挡日志临时文件，模拟日志无法落盘。
	assert(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(DIR + "reward_pending.cfg.tmp")) == OK)
	assert(script.commit() != OK)
	assert(not script._pending.is_empty())
	assert(not FileAccess.file_exists(DIR + "progress.cfg"))
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + "reward_pending.cfg.tmp")) == OK)
	assert(script.recover() == OK)
	assert(script._pending.is_empty())
	# 再次恢复不重复增加奖励。
	assert(script.recover() == OK)
	var progress_path := DIR + "progress.cfg"
	var levels_path := DIR + "level_state.cfg"
	var before_progress := FileAccess.get_file_as_string(progress_path)
	var before_levels := FileAccess.get_file_as_string(levels_path)
	assert(before_progress == progress.encode_to_text() and before_levels == levels.encode_to_text())

	# 可解析的空白、半份存档和内部类型错误都会阻止整个日志重放。
	progress.set_value("progress", "coins", {"wen": 900})
	levels.set_value("levels", "preview", {"lv": "损坏"})
	var journal := ConfigFile.new()
	for invalid in ["", "[levels]\ncurrent=7", levels.encode_to_text()]:
		journal.set_value("transaction", "files", {progress_path: progress.encode_to_text(), levels_path: invalid})
		assert(journal.save(script.JOURNAL) == OK)
		var before_journal := FileAccess.get_file_as_string(script.JOURNAL)
		assert(script.recover() == ERR_FILE_CORRUPT)
		assert(FileAccess.get_file_as_string(progress_path) == before_progress)
		assert(FileAccess.get_file_as_string(levels_path) == before_levels)
		assert(FileAccess.get_file_as_string(script.JOURNAL) == before_journal)
	levels.set_value("levels", "preview", {"lv": 7, "forge": 20})
	journal.set_value("transaction", "files", {progress_path: progress.encode_to_text(), levels_path: levels.encode_to_text()})
	assert(journal.save(script.JOURNAL) == OK)
	assert(script.recover() == OK and script.recover() == OK)
	assert(FileAccess.get_file_as_string(progress_path) == progress.encode_to_text())
	assert(FileAccess.get_file_as_string(levels_path) == levels.encode_to_text())

	# 旧格式至少要有关卡和一份奖励快照。
	journal.set_value("transaction", "files", {levels_path: levels.encode_to_text()})
	assert(journal.save(script.JOURNAL) == OK)
	assert(script.recover() == ERR_FILE_CORRUPT)
	assert(FileAccess.get_file_as_string(levels_path) == levels.encode_to_text())
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(script.JOURNAL)) == OK)

	# 让正常事务写出带校验值的日志，再模拟丢失一整份快照。
	var forge_path := DIR + "forge.cfg"
	var forge := _snapshot(script.REWARD_SCHEMAS[forge_path])
	forge.set_value("res", "ores", 100)
	assert(script.begin() == OK)
	progress.set_value("progress", "coins", {"wen": 1900})
	levels.set_value("levels", "first_clear", {"6": true, "7": true})
	assert(script.write(progress, progress_path) == OK)
	assert(script.write(levels, levels_path) == OK)
	assert(script.write(forge, forge_path) == OK)
	var target_blocker := ProjectSettings.globalize_path(progress_path + ".tmp")
	assert(DirAccess.make_dir_absolute(target_blocker) == OK)
	assert(script.commit() != OK)
	assert(DirAccess.remove_absolute(target_blocker) == OK)
	var original_journal := FileAccess.get_file_as_string(script.JOURNAL)
	journal.clear()
	assert(journal.parse(original_journal) == OK)
	var snapshot: Dictionary = journal.get_value("transaction", "snapshot")
	assert(snapshot.size() == 3 and journal.has_section_key("transaction", "sha256"))
	var before_retry := {
		progress_path: FileAccess.get_file_as_string(progress_path),
		levels_path: FileAccess.get_file_as_string(levels_path),
		forge_path: FileAccess.get_file_as_string(forge_path),
	}
	for missing in [true, false]:
		var damaged := snapshot.duplicate()
		if missing:
			damaged.erase(forge_path)
		else:
			damaged[progress_path] = before_retry[progress_path] # 数据本身合法，但属于旧的事务。
		journal.set_value("transaction", "snapshot", damaged)
		assert(journal.save(script.JOURNAL) == OK)
		assert(script.recover() == ERR_FILE_CORRUPT)
		for path in before_retry:
			assert(FileAccess.get_file_as_string(path) == before_retry[path])
	journal.set_value("transaction", "snapshot", snapshot)
	journal.erase_section_key("transaction", "sha256")
	assert(journal.save(script.JOURNAL) == OK and script.recover() == ERR_FILE_CORRUPT)
	journal.clear()
	assert(journal.parse(original_journal) == OK and journal.save(script.JOURNAL) == OK)
	assert(script.recover() == OK and script.recover() == OK)
	for path in [progress_path, levels_path, forge_path]:
		assert(FileAccess.get_file_as_string(path) == snapshot[path])
		assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	print("PASS: legacy and checksummed journal recovery; missing and changed snapshots preserve existing saves")
	if not _recover_after_process_kill():
		quit(1)
		return
	quit()

func _crash_dir(parent_pid: int) -> String:
	return "user://audit_reward_crash_%d/" % parent_pid

func _child_arguments(phase: String) -> PackedStringArray:
	return ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", SELF, "--",
		"--reward-save-child=%s:%d" % [phase, OS.get_process_id()]]

func _recover_after_process_kill() -> bool:
	var directory := _crash_dir(OS.get_process_id())
	var marker_path := directory + "partial_written"
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(directory)):
		push_error("Reward crash fixture already exists")
		return false
	var pid := OS.create_process(OS.get_executable_path(), _child_arguments("interrupt"), false)
	if pid <= 0:
		push_error("Could not start reward writer")
		return false
	var deadline := Time.get_ticks_msec() + 8000
	while not FileAccess.file_exists(marker_path) and OS.is_process_running(pid) and Time.get_ticks_msec() < deadline:
		OS.delay_msec(20)
	var staged := FileAccess.get_file_as_string(marker_path) == "partial_written"
	var killed := OS.is_process_running(pid) and OS.kill(pid) == OK
	deadline = Time.get_ticks_msec() + 2000
	while killed and OS.is_process_running(pid) and Time.get_ticks_msec() < deadline:
		OS.delay_msec(20)
	if not staged or not killed or OS.is_process_running(pid):
		push_error("Reward writer did not reach the partial write or could not be terminated")
		return false
	var output := []
	if OS.execute(OS.get_executable_path(), _child_arguments("recover"), output, true) != 0:
		push_error("Fresh process recovery failed: " + str(output))
		return false
	if not "PASS: fresh process recovered partial reward transaction" in str(output):
		push_error("Recovery child did not confirm the recovered transaction: " + str(output))
		return false
	print("PASS: killed reward writer after partial persistence and recovered exactly once in a fresh process")
	return true

func _run_child(phase: String, directory: String) -> void:
	create_timer(12.0).timeout.connect(func(): quit(4))
	var script := _journal_script(directory)
	var level_path := directory + "level_state.cfg"
	var progress_path := directory + "progress.cfg"
	var forge_path := directory + "forge.cfg"
	var blocker := ProjectSettings.globalize_path(forge_path + ".tmp")
	if phase == "interrupt":
		assert(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(directory)) == OK)
		var levels := _snapshot(script.REWARD_SCHEMAS[level_path])
		var progress := _snapshot(script.REWARD_SCHEMAS[progress_path])
		var forge := _snapshot(script.REWARD_SCHEMAS[forge_path])
		levels.set_value("levels", "first_clear", {"6": true})
		progress.set_value("progress", "coins", {"wen": 120})
		forge.set_value("res", "ores", 4)
		assert(script.write(levels, level_path) == OK)
		assert(script.write(progress, progress_path) == OK)
		assert(script.write(forge, forge_path) == OK)
		assert(script.begin() == OK)
		levels.set_value("levels", "first_clear", {"6": true, "7": true})
		progress.set_value("progress", "coins", {"wen": 1120})
		forge.set_value("res", "ores", 104)
		assert(script.write(levels, level_path) == OK)
		assert(script.write(progress, progress_path) == OK)
		assert(script.write(forge, forge_path) == OK)
		assert(DirAccess.make_dir_absolute(blocker) == OK and script.commit() != OK)
		assert(FileAccess.file_exists(script.JOURNAL))
		_check_disk(level_path, progress_path, forge_path, 4)
		var staged_path := directory + "partial_written"
		var marker := FileAccess.open(staged_path + ".tmp", FileAccess.WRITE)
		assert(marker != null)
		marker.store_string("partial_written")
		marker.close()
		assert(DirAccess.rename_absolute(ProjectSettings.globalize_path(staged_path + ".tmp"),
			ProjectSettings.globalize_path(staged_path)) == OK)
		return
	_check_disk(level_path, progress_path, forge_path, 4)
	assert(DirAccess.remove_absolute(blocker) == OK)
	assert(script.recover() == OK and not FileAccess.file_exists(script.JOURNAL))
	_check_disk(level_path, progress_path, forge_path, 104)
	assert(script.recover() == OK)
	_check_disk(level_path, progress_path, forge_path, 104)
	for path in [level_path, progress_path, forge_path, directory + "partial_written"]:
		assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK)
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(directory)) == OK)
	print("PASS: fresh process recovered partial reward transaction")
	quit()

func _check_disk(level_path: String, progress_path: String, forge_path: String, ores: int) -> void:
	var cfg := ConfigFile.new()
	assert(cfg.load(level_path) == OK and cfg.get_value("levels", "first_clear") == {"6": true, "7": true})
	cfg.clear()
	assert(cfg.load(progress_path) == OK and cfg.get_value("progress", "coins") == {"wen": 1120})
	cfg.clear()
	assert(cfg.load(forge_path) == OK and cfg.get_value("res", "ores") == ores)
