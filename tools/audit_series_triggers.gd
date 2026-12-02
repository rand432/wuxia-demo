extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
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
	b._run_over=true; b._stats["atk"]=0.0; b._series_tick(20.0)
	_check("结算后不触发", b._stats["atk"]==0.0)
	print("[SERIES] atk=%f" % b._stats["atk"])
	print("PASS: series triggers" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[SERIES] PASS " if ok else "[SERIES] FAIL ")+n); if not ok: fails.append(n)
