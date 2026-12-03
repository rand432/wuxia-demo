extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
const SD:=preload("res://shared/series_data.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[YJ] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=10
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false); b._run_over=false
	for id in ["ip_yx_c1","ip_yx_c2","ip_jj_t1","ip_jj_t2"]: b._card_db[id]=SD.card_entry(id)
	var a0=float(b._stats["atk"])
	b._add_card("ip_yx_c1")
	_check("素材一", b._proto_ygo_mats.size()==1 and b._cards.size()==1)
	b._add_card("ip_yx_c2")
	_check("召唤释放一格", b._proto_ygo_mats.is_empty() and b._cards.size()==1)
	_check("召唤加攻", float(b._stats["atk"])>a0)
	var a1=float(b._stats["atk"])
	b._add_card("ip_jj_t1")
	_check("替身标记/加攻", b._proto_jojo and float(b._stats["atk"])>a1)
	var a2=float(b._stats["atk"])
	b._add_card("ip_jj_t2")
	_check("替身只加一次", b._proto_jojo_done)
	print("[YJ] cards=%d atk=%f jojo=%s" % [b._cards.size(),float(b._stats["atk"]),str(b._proto_jojo)])
	print("PASS: ygo/jojo" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[YJ] PASS " if ok else "[YJ] FAIL ")+n); if not ok: fails.append(n)
