extends Control
const Iso := preload("res://tools/test_isolation.gd")
const BATTLE := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const GS := preload("res://shared/game_state.gd")
const BattleArt := preload("res://kushou/battle_art.gd")

class StallBattleProbe extends "res://kushou/battle_ui.gd":
	var update_ms := 0.0
	var skills_ms := 0.0
	var cast_ms := 0.0
	var cast_aid := "-"

	func _process(delta: float) -> void:
		skills_ms = 0.0
		cast_ms = 0.0
		cast_aid = "-"
		var started := Time.get_ticks_usec()
		super._process(delta)
		update_ms = float(Time.get_ticks_usec() - started) / 1000.0

	func _tick_skills(delta: float) -> void:
		var started := Time.get_ticks_usec()
		super._tick_skills(delta)
		skills_ms = float(Time.get_ticks_usec() - started) / 1000.0

	func _cast_skill(index: int) -> void:
		var aid := str(_skills[index]["aid"]) if index >= 0 and index < _skills.size() else "-"
		var started := Time.get_ticks_usec()
		super._cast_skill(index)
		var elapsed := float(Time.get_ticks_usec() - started) / 1000.0
		if elapsed > cast_ms:
			cast_ms = elapsed
			cast_aid = aid

var b = null
var scenario := "normal"
var duration := 30.0
var warm := 4.0
var run_seed := 20261116
var level := 6
var blade_count := 1
var sync_casts := false
var native_window := false
var trace_stalls := false
var next_sync_cast := 0.0
var synchronized_casts := 0
var t := 0.0
var samples: Array[float] = []
var first_samples: Array[float] = []
var stalls: Array[String] = []
var max_frame_ms := 0.0
var max_frame_at := 0.0
var peak_live := 0
var peak_nodes := 0
var peak_fx_live := 0
var peak_fx_pool := 0
var peak_skill_blades := 0
var peak_skill_bursts := 0
var mixed_skill_frames := 0
var load_ms := 0.0
var done := false
var prime_cd := 0.0
var skill_cd := 0.0
var boss_primed := false
var last_us := 0

func _exit_tree() -> void:
	print("[PERF] exit_tree")

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		print("[PERF] predelete")

func _ready() -> void:
	var isolation_error := Iso.verify()
	if not isolation_error.is_empty():
		print("[PERF] REJECT " + isolation_error)
		get_tree().quit(2)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--scenario="): scenario = arg.get_slice("=", 1)
		if arg.begins_with("--duration="): duration = clampf(float(arg.get_slice("=", 1)), 5.0, 120.0)
		if arg.begins_with("--warm="): warm = clampf(float(arg.get_slice("=", 1)), 0.0, 20.0)
		if arg.begins_with("--seed="): run_seed = int(arg.get_slice("=", 1))
		if arg.begins_with("--level="): level = clampi(int(arg.get_slice("=", 1)), 5, 10)
		if arg.begins_with("--blades="): blade_count = clampi(int(arg.get_slice("=", 1)), 1, 24)
		if arg == "--sync-casts": sync_casts = true
		if arg == "--native-window": native_window = true
		if arg == "--trace-stalls": trace_stalls = true
	process_mode = PROCESS_MODE_ALWAYS
	seed(run_seed)
	LS.ensure_loaded()
	LS.current_level = level
	GS.ensure_loaded()
	_spawn_battle.call_deferred()

func _spawn_battle() -> void:
	var t0 := Time.get_ticks_usec()
	b = BATTLE.instantiate()
	if trace_stalls:
		b.set_script(StallBattleProbe)
	var battle_parent: Node = get_tree().root if native_window else self
	battle_parent.add_child(b)
	load_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	if b._tut != null:
		b._tut.cancel()
		b._tut.queue_free()
		b._tut = null
	b._tutorial_pause(false)
	b.set_process(true)
	if b._core != null:
		b._core.set_process(true)
	last_us = Time.get_ticks_usec()
	if b._core != null:
		b._core.hero["hp_max"] = 1000000.0
		b._core.hero["hp"] = 1000000.0
	if scenario == "skill_swarm":
		_prepare_skill_swarm()
		next_sync_cast = warm + 1.0
	print("[PERF] start scenario=" + scenario + " project=" + OS.get_user_data_dir())

func _process(dt: float) -> void:
	if b == null or done:
		return
	var now := Time.get_ticks_usec()
	var frame_ms := float(now - last_us) / 1000.0
	last_us = now
	t += dt
	if b._core.hero != null and float(b._core.hero.get("hp", 0.0)) < 900000.0:
		b._core.hero["hp"] = float(b._core.hero["hp_max"])
	if get_tree().paused:
		get_tree().paused = false
	if Engine.get_process_frames() % 60 == 0:
		print("[PERF] tick t=%.1f over=%s paused=%s hp=%.0f foes=%d" % [t, str(b._run_over), str(get_tree().paused), float(b._core.hero.get("hp", -1.0)), b._core.foes.size()])
	if t < warm:
		if t > 0.5:
			_prime()
		return
	if first_samples.size() < 60:
		first_samples.append(frame_ms)
	samples.append(frame_ms)
	if frame_ms > max_frame_ms:
		max_frame_ms = frame_ms
		max_frame_at = t
	if trace_stalls and frame_ms > 33.3:
		stalls.append("[STALL] t=%.3f frame=%d ms=%.2f battle_update_ms=%.2f non_battle_ms=%.2f skills_ms=%.2f cast_ms=%.2f cast_aid=%s process_monitor_ms=%.2f physics_monitor_ms=%.2f draw_calls=%d objects=%d primitives=%d wave=%d foes=%d kills=%d queued_poses=%d blades=%d bursts=%d" % [
			t, Engine.get_process_frames(), frame_ms, b.update_ms, maxf(0.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 - b.update_ms), b.skills_ms, b.cast_ms, b.cast_aid, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), int(b._core.wave), b._core.foes.size(), b._kills,
			b._hero_token._pending_skill_poses.size(), b._fx_front.skill_blades.size(), b._fx_front.skill_bursts.size()])
	peak_live = maxi(peak_live, b._core.live_foes())
	peak_nodes = maxi(peak_nodes, get_tree().get_node_count())
	peak_fx_live = maxi(peak_fx_live, b._frame_fx_live)
	peak_fx_pool = maxi(peak_fx_pool, b._frame_fx_pool.size())
	if scenario == "skill_swarm":
		if sync_casts and t >= next_sync_cast:
			next_sync_cast += 8.0
			synchronized_casts += 1
			for skill: Dictionary in b._skills:
				skill["cd_t"] = 0.0
			b._mp = float(b._mp_max)
		var blades: int = b._fx_front.skill_blades.size()
		var bursts: int = b._fx_front.skill_bursts.size()
		peak_skill_blades = maxi(peak_skill_blades, blades)
		peak_skill_bursts = maxi(peak_skill_bursts, bursts)
		var visible_blade := false
		for blade: Dictionary in b._fx_front.skill_blades:
			if float(blade["age"]) >= 0.0:
				visible_blade = true
				break
		if visible_blade:
			var other_skill: bool = b._hero_token._ram_roll >= 0.0
			for burst: Dictionary in b._fx_front.skill_bursts:
				if float(burst["age"]) >= 0.0 and int(burst["row"]) != BattleArt.SkillFrame.BLADE_IMPACT:
					other_skill = true
					break
			if other_skill:
				mixed_skill_frames += 1
	if not scenario.is_empty() and scenario != "normal":
		prime_cd -= dt
		if prime_cd <= 0.0:
			prime_cd = 0.02
			_prime()
	if scenario == "boss":
		skill_cd -= dt
		if skill_cd <= 0.0:
			skill_cd = 2.0
			if b._core != null and b.has_method("_cast_skill") and b._skills.size() > 0:
				b._cast_skill(0)
	if t >= warm + duration:
		done = true
		_report()
		get_tree().quit(0)

func _prepare_skill_swarm() -> void:
	b._core.attr_set_base("mp", 2000.0)
	b._mp = 2000.0
	for aid in LS.god_ids():
		b._grant_ancestor(aid)
		if not b.SKILL_DEFS.has(aid):
			continue
		var skill: Dictionary = b.SKILL_DEFS[aid].duplicate()
		skill.merge({"aid": aid, "cd_t": 0.0}, true)
		b._skills.append(skill)
	b._anc_mod["liuqingqing"] = {"aura": 1.0}
	if blade_count > 1:
		b._anc_mod["qingluan"] = {"knife": blade_count - 1, "volley": 1.0, "pierce": 2.0}

func _prime() -> void:
	if b == null or b._core == null:
		return
	var core = b._core
	match scenario:
		"swarm", "skill_swarm":
			if core.foes.size() < 34:
				core._spawn_foe("normal", 1.0, 1.0)
			elif core.foes.size() < 40:
				core._spawn_foe("champion", 1.0, 1.0, false, 6, "挑战怪")
		"boss":
			if not boss_primed and t > 1.0:
				boss_primed = true
				core._spawn_foe("boss", 1.0, 1.0, true, 18, "压力首领")
			elif core.foes.size() < 30:
				core._spawn_foe("normal", 1.0, 1.0)
		_:
			pass

func _pct(arr: Array[float], p: float) -> float:
	if arr.is_empty(): return 0.0
	var a := arr.duplicate()
	a.sort()
	var idx := clampi(int(round(float(a.size() - 1) * p)), 0, a.size() - 1)
	return float(a[idx])

func _report() -> void:
	var over := 0
	var over50 := 0
	for frame_ms in samples:
		if frame_ms > 33.3: over += 1
		if frame_ms > 50.0: over50 += 1
	var adapter := RenderingServer.get_video_adapter_name()
	var viewport := get_viewport().get_visible_rect().size
	print("[PERF] scenario=%s seed=%d duration=%.0fs warm=%.0fs viewport=%dx%d renderer=%s adapter=%s" % [
		scenario, run_seed, duration, warm, int(viewport.x), int(viewport.y), str(ProjectSettings.get_setting("rendering/renderer/rendering_method")), adapter])
	print("[PERF] frames=%d p50=%.2f p95=%.2f p99=%.2f max=%.2f max_at=%.1fs over33=%d over50=%d first60_max=%.2f load_ms=%.1f" % [
		samples.size(), _pct(samples, 0.50), _pct(samples, 0.95), _pct(samples, 0.99),
		max_frame_ms, max_frame_at, over, over50, _pct(first_samples, 1.0), load_ms])
	print("[PERF] peak_live=%d peak_nodes=%d peak_fx_live=%d peak_fx_pool=%d core_wave=%d kills=%d" % [
		peak_live, peak_nodes, peak_fx_live, peak_fx_pool, int(b._core.wave), int(b._kills)])
	if scenario == "skill_swarm":
		print("[PERF] level=%d configured_blades=%d peak_skill_blades=%d peak_skill_bursts=%d mixed_skill_frames=%d synchronized_casts=%d" % [
			level, blade_count, peak_skill_blades, peak_skill_bursts, mixed_skill_frames, synchronized_casts])
	for stall in stalls:
		print(stall)
