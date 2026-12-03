extends SceneTree
const Battle := preload("res://kushou/battle_ui.tscn")
const LS := preload("res://shared/level_state.gd")
const SeriesData := preload("res://shared/series_data.gd")
func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\", "/").ends_with("wuxia-regression"):
		quit(2)
		return
	call_deferred("_run")
func _run() -> void:
	LS.ensure_loaded()
	LS.current_level = 5
	var battle = Battle.instantiate()
	root.add_child(battle)
	battle._crystal = 100
	battle._show_draw(true)
	var first_id := str(battle._draw_cards[0].data.get("_id", ""))
	assert(battle._crystal == 80 and battle._draw_layer.visible)
	battle._show_draw(false)
	battle._show_draw(true)
	assert(battle._draw_layer.visible and battle._crystal == 80)
	assert(str(battle._draw_cards[0].data.get("_id", "")) == first_id)
	battle._cards.resize(10)
	battle._add_card("shiny_zhujue")
	assert(not battle._hero_jianpo)
	assert(not battle._acquired.has("shiny_zhujue"))
	battle._cards.clear()
	battle._draw_paid = true
	battle._draw_layer.visible = true
	battle._add_card("shiny_zl")
	assert(battle._acquired.has("shiny_zl"))
	assert(not battle._draw_paid and not battle._draw_layer.visible)
	var count: int = battle._devoured.size()
	assert(battle._merge_layers.size() == 1)
	var fly: Control = battle._merge_layers.front()
	battle._add_card("shiny_zl")
	assert(battle._devoured.size() == count and count == 1)
	await create_timer(0.3).timeout
	battle._end_run(false)
	assert(not fly.visible and battle._merge_layers.is_empty() and battle._merge_pending.is_empty())
	await create_timer(0.35).timeout
	assert(not is_instance_valid(fly) and not battle._tut.visible)
	battle.queue_free()
	await process_frame
	await _check_full_deck_draw()
	print("PASS: draw claim, full deck payment gates and slotless claim")
	quit()

func _check_full_deck_draw() -> void:
	const SECRET := "ip_xy_m1"
	var battle = Battle.instantiate()
	root.add_child(battle)
	battle.set_process(false)
	battle._core.set_process(false)
	var regular := str(battle._pool[0])
	var reserved_sets := {str(battle._card_db[regular]["set_id"]): true}
	for id: String in battle._card_db:
		if id == regular:
			continue
		var set_id := str(battle._card_db[id].get("set_id", ""))
		if reserved_sets.has(set_id):
			continue
		battle._cards.append(id)
		reserved_sets[set_id] = true
		if battle._cards.size() == 10:
			break
	assert(battle._cards.size() == 10)
	battle._page = 1
	battle._pool = [regular]
	battle._crystal = 100
	battle._show_draw(true)
	assert(battle._crystal == 100 and battle._draw_paid_count == 0 and not battle._draw_open)

	battle._card_db[SECRET] = SeriesData.card_entry(SECRET)
	battle._pool.append(SECRET)
	battle._show_draw(true)
	assert(battle._crystal == 80 and battle._draw_open)
	var secret = battle._draw_cards[0]
	assert(secret.data.get("_id") == SECRET and battle._draw_cards[1].data.is_empty())
	assert(str(secret.data.get("series_caption", "")).contains("免占格"))
	assert(secret._art_rect.texture != null)
	if DisplayServer.get_name() != "headless":
		battle._refresh_deck()
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png("res://../full-deck-secret.png") == OK)
	battle._show_draw(false)
	battle._show_draw(true)
	assert(battle._crystal == 80 and secret.data.get("_id") == SECRET)
	var attack: float = battle._stats["atk"]
	battle._on_draw_pick(secret)
	battle._on_draw_pick(secret)
	await create_timer(0.45).timeout
	assert(battle._acquired.has(SECRET) and battle._crystal == 80 and battle._draw_paid_count == 1)
	assert(battle._cards.size() == 10 and battle._page == 1 and not battle._draw_open)
	assert(is_equal_approx(battle._stats["atk"], attack + 2.0))

	# 已付的普通手牌在满格时保留，拒绝刷新和领取。腾格后继续领牌。
	var last: String = battle._cards.pop_back()
	battle._show_draw(true)
	var ordinary = battle._draw_cards[0]
	assert(ordinary.data.get("_id") == regular and battle._crystal == 59)
	battle._cards.append(last)
	battle._draw_free = 1
	battle._on_refresh()
	battle._on_draw_pick(ordinary)
	assert(battle._crystal == 59 and battle._draw_free == 1 and not battle._draw_anim)
	assert(battle._draw_paid and not battle._acquired.has(regular))
	battle._show_draw(false)
	battle._cards.pop_back()
	battle._show_draw(true)
	assert(battle._crystal == 59 and ordinary.data.get("_id") == regular)
	battle._on_draw_pick(ordinary)
	await create_timer(0.45).timeout
	assert(battle._acquired.has(regular) and battle._cards.size() == 10)
	assert(not battle._draw_open and battle._crystal == 59 and battle._draw_paid_count == 2)
	battle.queue_free()
	await process_frame
