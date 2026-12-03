extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
const SeriesData := preload("res://shared/series_data.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[SERIES] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=10
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false)
	b._core.running=true; b._core.intro_wait=0.0
	b._series_trigs=[]
	b._stats["atk"]=0.0
	b._series_register({"trigger":"every_sec","trigger_val":20,"own_key":"atk","own_val":2})
	b._series_tick(19.9)
	_check("每20秒未到不触发", b._stats["atk"]==0.0)
	b._series_tick(0.2)
	_check("每20秒到点+2", is_equal_approx(b._stats["atk"],2.0))
	b._series_trigs=[]
	b._stats["atk"]=0.0
	b._core.hero["hp_max"]=100.0; b._core.hero["hp"]=40.0
	b._series_register({"trigger":"condition","cond":{"hp_below":0.5},"own_key":"atk","own_val":3})
	b._series_tick(0.1)
	_check("低血条件+3", is_equal_approx(b._stats["atk"],3.0))
	b._series_tick(0.1)
	_check("条件只触发一次", is_equal_approx(b._stats["atk"],3.0))
	b._series_trigs=[]; b._stats["atk"]=0.0
	b._series_register({"trigger":"on_kill","trigger_val":30,"own_key":"atk","own_val":2})
	b._series_on_kill(29); _check("29杀不触发", b._stats["atk"]==0.0)
	b._series_on_kill(1); _check("30杀+2", is_equal_approx(b._stats["atk"],2.0))
	b._series_on_kill(30); _check("再30杀+2", is_equal_approx(b._stats["atk"],4.0))
	b._series_trigs=[]; b._stats["atk"]=0.0
	b._core.wave=1
	b._series_register({"trigger":"every_wave","own_key":"atk","own_val":2})
	b._series_tick(0.1); _check("同波不触发", b._stats["atk"]==0.0)
	b._core.wave=2; b._series_tick(0.1); _check("换波+2", is_equal_approx(b._stats["atk"],2.0))
	await _audit_paid_trigger()
	b._run_over=true; b._stats["atk"]=0.0; b._series_tick(20.0)
	_check("结算后不触发", b._stats["atk"]==0.0)
	print("[SERIES] atk=%f" % b._stats["atk"])
	print("PASS: series triggers" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)

func _audit_paid_trigger() -> void:
	const CARD_ID := "ip_cq_t1"
	b._series_trigs.clear()
	# 固定一张真实卡作可复现测试，扣费、选卡、飞入和触发走正常流程。
	b._card_db[CARD_ID] = SeriesData.card_entry(CARD_ID)
	b._pool = [CARD_ID]
	var cost: int = b._draw_cost()
	var balance: int = b._crystal
	b._show_draw(true)
	var choice = b._draw_cards[0]
	_check("付费后出现攻沙号令且只扣一次", b._crystal == balance - cost and choice.data.get("_id") == CARD_ID)
	b._on_draw_pick(choice)
	await create_timer(0.65).timeout
	_check("选卡后回到战斗并注册触发", b._acquired.has(CARD_ID) and not b._draw_open and b._series_trigs.size() == 1)
	if b._series_trigs.size() != 1:
		return
	var base: float = b._stats["atk"]
	b._toast_queue.clear()
	b._toast_busy = true
	b._series_on_kill(29)
	_check("首次触发之前无提示", b._toast_queue.is_empty() and b._stats["atk"] == base)
	b._series_on_kill(31)
	_check("同次多杀两次到账并合成一个首触发提示",
		is_equal_approx(b._stats["atk"], base + 4.0) and b._toast_queue.size() == 1
		and str(b._toast_queue[0]).contains("攻沙号令 · 攻击 +4"))
	var floats: int = b._core._floats.size()
	b._series_on_kill(30)
	b._series_on_kill(30)
	_check("后续触发继续到账且飘字限频", is_equal_approx(b._stats["atk"], base + 8.0)
		and b._toast_queue.size() == 1 and b._core._floats.size() == floats + 1)
	if DisplayServer.get_name() != "headless":
		b._toast_next()
		await RenderingServer.frame_post_draw
		_check("图形窗口显示首触发提示", b._toast_lb.visible and b._toast_lb.text.contains("攻沙号令 · 攻击 +4"))
		_check("首触发截图写入", root.get_texture().get_image().save_png("res://../first-trigger.png") == OK)

func _check(n:String,ok:bool):
	print(("[SERIES] PASS " if ok else "[SERIES] FAIL ")+n); if not ok: fails.append(n)
