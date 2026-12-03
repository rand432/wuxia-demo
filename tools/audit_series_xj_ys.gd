extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
const SD:=preload("res://shared/series_data.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[XJYS] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=10
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false); b._run_over=false
	for id in ["ip_xj_c1","ip_ys_c1","ip_ys_c2"]: b._card_db[id]=SD.card_entry(id)
	b._add_card("ip_xj_c1")
	var a0=float(b._stats["atk"])
	_check("剑势标记", b._proto_xj)
	b._proto_on_skill(); b._proto_on_skill(); b._proto_on_skill()
	_check("三次施法+3", is_equal_approx(float(b._stats["atk"]),a0+3.0))
	var a1=float(b._stats["atk"])
	b._add_card("ip_ys_c1")
	var a_single=float(b._stats["atk"])
	_check("单标记", b._proto_ys_marks.size()==1)
	b._add_card("ip_ys_c2")
	var a_double=float(b._stats["atk"])
	_check("双标记反应生效", b._proto_ys_marks.size()==2 and a_double>a_single)
	b._add_card("ip_ys_c1")
	_check("重复标记不叠加", is_equal_approx(float(b._stats["atk"]),a_double))
	print("[XJYS] xj_stacks=%d marks=%d atk=%f" % [b._proto_xj_stacks,b._proto_ys_marks.size(),float(b._stats["atk"])])
	print("PASS: xj/ys" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[XJYS] PASS " if ok else "[XJYS] FAIL ")+n); if not ok: fails.append(n)
