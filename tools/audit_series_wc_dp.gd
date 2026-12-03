extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
const SD:=preload("res://shared/series_data.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[WCDP] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=10
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false); b._run_over=false
	for id in ["ip_wow_k1","ip_dp_c1"]: b._card_db[id]=SD.card_entry(id)
	for i in 3:
		var f:Dictionary=b._core._spawn_foe("normal",1.0,1.0)
		f["x"]=300.0+i*30.0; f["y"]=500.0; f["hp"]=5000.0; f["hp_max"]=5000.0; f["still"]=true
	b._core.wave=1
	b._add_card("ip_wow_k1")
	_check("霜域标记", b._proto_wc)
	b._proto_wc_wave=0
	b._proto_tick()
	var cold_n=0
	for f_v in b._core.foes:
		if float((f_v as Dictionary).get("cold",0.0)) >= 2.0: cold_n+=1
	_check("新波冻结前排2只", cold_n==2)
	var cold_first=cold_n
	b._proto_tick()
	cold_n=0
	for f_v in b._core.foes:
		if float((f_v as Dictionary).get("cold",0.0)) >= 2.0: cold_n+=1
	_check("同波不重复冻结", cold_n==cold_first)
	b._add_card("ip_dp_c1")
	var atk0=float(b._stats["atk"])
	_check("异火标记", b._proto_dp)
	b._proto_on_skill(); b._proto_on_skill(); b._proto_on_skill()
	_check("三次蓄力+6", is_equal_approx(float(b._stats["atk"]), atk0+6.0))
	print("[WCDP] cold=%d stacks=%d atk=%f" % [cold_n,b._proto_dp_stacks,float(b._stats["atk"])])
	print("PASS: wc/dp" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[WCDP] PASS " if ok else "[WCDP] FAIL ")+n); if not ok: fails.append(n)
