extends SceneTree

const Battle := preload("res://kushou/battle_ui.tscn")
const Audio := preload("res://shared/audio.gd")
const Iso := preload("res://tools/test_isolation.gd")
const LevelState := preload("res://shared/level_state.gd")

func _initialize() -> void:
	var error := Iso.verify()
	if not error.is_empty():
		print("REJECT: " + error)
		quit(2)
		return
	call_deferred("_run")

func _press_skip(overlay: Control) -> void:
	var button := overlay.find_children("*", "Button", true, false)[0] as Button
	assert(button.text == "跳过")
	if DisplayServer.get_name() == "headless":
		button.pressed.emit()
		return
	var point := button.get_global_transform() * (button.size * 0.5)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		root.push_input(event, true)

func _run() -> void:
	# 其他用例可能留下当前教学关号，视频回归固定到无强制提示的首关。
	LevelState.ensure_loaded()
	LevelState.current_level = 1
	var battle = Battle.instantiate()
	root.add_child(battle)
	await create_timer(0.65).timeout
	var clip: String = battle._series_video("ip_xiyou", "ip_xy_h1")
	assert(not battle._play_video_beat("res://missing.ogv"))
	battle._series_trigs = [{"kind": "delayed", "t": 0.0, "val": 100.0}]
	var clock: float = battle._run_time
	var music_db := Audio._music_target_db()
	battle._core._gesture_start = Vector2(100.0, 100.0)
	assert(battle._play_video_beat(clip) and not battle._play_video_beat(clip))
	var old_id: int = battle._beat_video.get_instance_id()
	await create_timer(0.35).timeout
	assert(is_equal_approx(battle._run_time, clock) and is_equal_approx(battle._series_trigs[0]["t"], 0.0))
	assert(not battle._field_input_allowed() and battle._core._gesture_start == Vector2.INF)
	assert(is_equal_approx(Audio._music_target_db(), music_db + linear_to_db(0.6)))
	var active := Audio._bgm_b if Audio._use_a else Audio._bgm_a
	if DisplayServer.get_name() != "headless":
		var player: VideoStreamPlayer = battle._beat_video
		assert(player.is_playing() and active.playing and is_equal_approx(active.volume_db, Audio._music_target_db()))
		var frame_size := player.get_video_texture().get_size()
		assert(frame_size.y > 0 and absf(player.size.aspect() - frame_size.aspect()) < 0.01)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://../video-skip.png") == OK)
	_press_skip(battle._beat_video_overlay)
	await create_timer(0.35).timeout
	assert(battle._beat_video == null and battle._field_input_allowed() and battle._run_time > clock)
	assert(is_equal_approx(Audio._music_target_db(), music_db))
	if is_instance_valid(active) and active.playing:
		assert(is_equal_approx(active.volume_db, music_db))

	battle._show_draw(true)
	assert(battle._draw_open and battle._play_video_beat(clip))
	battle._close_beat_video(old_id)
	assert(battle._beat_video != null)
	battle.handle_back_request()
	assert(battle._beat_video == null and battle._draw_open and not battle._field_input_allowed())
	var draw_delay: float = battle._series_trigs[0]["t"]
	await create_timer(0.2).timeout
	assert(is_equal_approx(battle._series_trigs[0]["t"], draw_delay))
	battle._show_draw(false)
	assert(battle._play_video_beat(clip))
	var elapsed := 0.0
	while battle._beat_video != null and elapsed < 9.5:
		await create_timer(0.1).timeout
		elapsed += 0.1
	assert(battle._beat_video == null and elapsed < 8.5, "clip must finish before watchdog")

	assert(battle._play_video_beat(clip))
	battle._end_run(false)
	assert(battle._beat_video == null and is_equal_approx(Audio._music_target_db(), music_db))
	battle.queue_free()
	await process_frame
	print("PASS: cinematic playback, aspect ratio, pause, BGM duck, skip, back and settlement")
	Audio.quit_cleanly()
