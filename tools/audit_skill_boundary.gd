extends SceneTree
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const GS := preload("res://shared/game_state.gd")
const Audio := preload("res://shared/audio.gd")
const BattleArt := preload("res://kushou/battle_art.gd")
class FreeProbe extends "res://kushou/battle_ui.gd":
	func _roll_skill_free_cast() -> bool: return true

func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").ends_with("wuxia-regression"):
		quit(2)
		return
	call_deferred("_run")

func _battle(free := false):
	LS.ensure_loaded()
	LS.current_level = 6
	GS.skill_lv = {}
	var b = FreeProbe.new() if free else Battle.instantiate()
	root.add_child(b)
	b.set_process(false)
	var c = b._core
	c.set_process(false)
	c.foes.clear()
	c.attr_set_base("crit", 0.0)
	c.hero["atk"] = 100.0
	c.hero["lucky"] = 0.0
	c.kill_heal = 0.0
	b._curio_id = ""
	return b

func _foe(c, distance: float, hp: float) -> Dictionary:
	c._spawn_foe()
	var f: Dictionary = c.foes.back()
	f.merge({"hp": hp, "hp_max": 1000.0, "res_metal": 0.0, "res_wood": 0.0, "res_water": 0.0, "res_earth": 0.0, "vuln_pct": 0.0, "wood_vuln": 0.0, "shield": false, "x": c.hero_pos.x, "y": c.hero_pos.y - distance}, true)
	return f

func _skill(b, aid: String) -> Dictionary:
	var sk: Dictionary = b.SKILL_DEFS[aid].duplicate(true)
	sk.merge({"aid": aid, "cd_t": 0.0}, true)
	return sk

func _audit_cast_poses() -> bool:
	var b = _battle()
	var c = b._core
	var token = b._hero_token
	token.set_process(false)
	_foe(c, 60.0, 100000.0)
	c.attr_set_base("mp", 1000.0)
	b._mp = 1000.0
	var mana_cost := 0.0
	for aid in ["chenshi", "liuqingqing", "qingluan", "gundilong", "xiaoqier"]:
		var skill := _skill(b, aid)
		b._skills.append(skill)
		mana_cost += float(skill["mp"])
	b._tick_skills(0.0)
	assert(is_equal_approx(b._mp, 1000.0 - mana_cost))
	assert(b._skills.all(func(skill): return skill["cd_t"] > 0.0))
	assert(token._skill_row == 0 and token._pending_skill_poses.size() == 4)
	assert(b._fx_front.skill_blades.is_empty())
	assert(token.skill_atlas.get_size() == Vector2(512, 640))
	# 普通出剑和朝向变化不覆盖正在播放的专属动作；长帧只消耗旧计时。
	var frames := {}
	var first_blade_pose := -1
	for tick in range(78):
		token.play_attack(Vector2.LEFT * 20.0)
		token._process(1.0 / 60.0)
		if first_blade_pose < 0 and not b._fx_front.skill_blades.is_empty():
			first_blade_pose = token._skill_row
		if token._sprite.texture == token.skill_atlas:
			frames[token._frame_index] = true
	assert(frames.keys() == range(20) and token._sprite.texture == token._frame_atlas)
	assert(first_blade_pose == 2)
	var released := []
	token.play_skill_cast(2, Vector2.RIGHT, func(): released.append(true))
	token.set_ram_roll(0.5)
	token._process(0.18)
	assert(released.is_empty())
	token.set_ram_roll(-1.0)
	token._process(0.18)
	assert(released.size() == 1)
	token.cancel_cast_poses()
	for boundary in ["long_frame", "down", "backwash", "result"]:
		token.play_skill_cast(3, Vector2.LEFT)
		token.play_skill_cast(2, Vector2.RIGHT)
		token.play_skill_cast(-1, Vector2.RIGHT)
		token.face(1)
		token._process(0.01)
		assert(token._sprite.flip_h and token._skill_row == 3 and token._pending_skill_poses.size() == 1)
		match boundary:
			"down":
				token.play_down(true)
			"backwash":
				b._backwash()
			"result":
				b._end_run(false)
		token._process(1.0)
		assert(token._pending_skill_poses.is_empty() and token._skill_row == -1)
		assert(token._sprite.texture == token._frame_atlas)
	b.queue_free()
	return true

func _audit_family_impacts(aid: String, stars: int) -> void:
	var b = _battle()
	var c = b._core
	var token = b._hero_token
	token.set_process(false)
	GS.stars[aid] = maxi(0, stars)
	b._grant_ancestor(aid)
	for tier in range(stars + 1):
		for card in 3:
			b._add_card("%s_t%d_%d" % [aid, tier, card])
	var targets := [_foe(c, 80.0, 1000.0), _foe(c, 155.0, 1000.0), _foe(c, 220.0, 1000.0)]
	targets[0]["x"] -= 45.0
	targets[1]["x"] += 45.0
	var bone := aid == "chenshi"
	var skill := _skill(b, aid)
	b._skills = [skill]
	b._mp = 100.0
	b._tick_skills(0.0)
	assert(b._fx_front.skill_bursts.is_empty() and token._skill_row == (0 if bone else 4))
	assert(b._mp == 100.0 - float(skill["mp"]) + (20.0 if stars >= 1 else 0.0))
	assert(is_equal_approx(float(skill["cd_t"]), float(skill["cd"]) * (0.88 if stars >= 1 else 1.0)))
	token._process(0.14)
	var impacts: Array = b._fx_front.skill_bursts
	var hits := 2 if stars >= 2 else 1
	assert(impacts.size() == hits)
	for i in targets.size():
		var target: Dictionary = targets[i]
		assert((float(target["hp"]) < 1000.0) == (i < hits))
		assert(target.has("_skill_stun_end") == (i < hits and stars >= 5))
		if i >= hits:
			continue
		var burst: Dictionary = impacts[i]
		var rect: Rect2 = burst["rect"]
		assert(burst["row"] == (BattleArt.SkillFrame.BONE_STRIKE if bone else BattleArt.SkillFrame.QUICK_GRAB))
		assert(rect.get_center() == Vector2(target["x"], target["y"] - 26.0))
		assert(is_equal_approx(float(burst["age"]), -i * (0.045 if bone else 0.07)))
		var base_extent := 127.0 if bone else 124.0
		assert(rect.size.x > base_extent if stars >= 0 else rect.size.x == base_extent)
		assert(bool(burst["flip_h"]) == (not bone and i == 0))
		var base_duration := 0.34 if bone else 0.29
		assert(is_equal_approx(float(burst["duration"]), base_duration + (0.05 if stars >= 5 else 0.0)))
	b.queue_free()
	await process_frame
	GS.stars[aid] = 0

func _run() -> void:
	seed(20261124)   # 用例依赖随机刷怪类型；固定随机序列避免偶发误报
	for aid in ["chenshi", "xiaoqier"]:
		for mode in ["normal", "result", "epoch", "dead", "stopped", "removed"]:
			var b = _battle()
			var c = b._core
			var primary := _foe(c, 20.0, 1.0)
			var other := _foe(c, 40.0, 1000.0)
			var sk := _skill(b, aid)
			b._anc_mod[aid] = {"tgt_add": 1, "para_s": 1.0}
			b._skills = [sk]
			b._mp = 1000.0
			var kills: int = b._kills
			var money: int = b._wen
			var replacement: Array = []
			c.kill.connect(func(_n):
				c._kill_foe(primary) # 重入不能再发奖励。
				if mode == "result": b._end_run(false)
				elif mode == "dead": c.hero["hp"] = 0.0
				elif mode == "stopped": c.running = false
				elif mode == "removed": c.foes.erase(other)
				elif mode == "epoch":
					c.clear_enemy_attacks()
					c.foes.clear()
					replacement.append(_foe(c, 40.0, 1000.0)))
			b._cast_skill(0)
			assert(primary.get("_death_settled", false) and b._kills == kills + 1 and b._wen > money)
			assert(b._mp == 1000.0 - sk["mp"] and sk["cd_t"] > 0.0)
			if mode == "normal":
				var damage := 140.0 if aid == "chenshi" else 70.0
				var _got2: float = 1000.0 - float(other["hp"])
				assert(absf(_got2 - damage) <= maxf(1.0, damage * 0.05) and other["para"] == 1.0)
			else:
				assert(other["hp"] == 1000.0 and float(other.get("para", 0.0)) == 0.0)
				if mode == "epoch": assert(replacement[0]["hp"] == 1000.0)
				elif mode in ["result", "dead", "stopped"]:
					sk["cd_t"] = 0.0
					var mana: float = b._mp
					b._cast_skill(0)
					b._tick_skills(1.0)
					assert(b._mp == mana and sk["cd_t"] == 0.0 and other["hp"] == 1000.0)
			c._kill_foe(primary)
			assert(b._kills == kills + 1)
			b.queue_free()
			await process_frame
	# 自动施法同一批：第一招致死回调清场，下一招不扣内力、不启动CD。
	for free in [false, true]:
		var b = _battle(free)
		var c = b._core
		var primary := _foe(c, 20.0, 1.0)
		var first := _skill(b, "chenshi")
		var second := _skill(b, "xiaoqier")
		second["mp"] = 0.0
		b._skills = [first, second]
		b._mp = 17.0 if free else 100.0
		if free:
			b._curio_id = "dingfengzhu"
			b._curio_lv = 5
		var replacement: Array = []
		c.kill.connect(func(_n):
			c.clear_enemy_attacks()
			c.foes.clear()
			replacement.append(_foe(c, 40.0, 1000.0)))
		b._tick_skills(0.0)
		assert(primary.get("_death_settled", false) and replacement[0]["hp"] == 1000.0)
		assert(first["cd_t"] > 0.0 and second["cd_t"] == 0.0 and b._mp == (17.0 if free else 10.0))
		assert(b._curio_mana_regen_left == 0.0) # 中止后不再启动后续回蓝特效，免费施法临时内力已还原。
		b.queue_free()
		await process_frame
	assert(_audit_cast_poses())
	await process_frame
	for aid in ["chenshi", "xiaoqier"]:
		for stars in [-1, 2, 5]:
			await _audit_family_impacts(aid, stars)
	print("PASS: bone and grab frames release with the caster pose and follow real family damage, targets and paralysis")
	print("PASS: cast lifecycle, same-tick mana and cooldowns, all 20 skill frames, facing, and cancel on death/replay/result")
	Audio.quit_cleanly()
