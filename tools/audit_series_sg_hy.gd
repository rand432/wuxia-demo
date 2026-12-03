extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
const SD:=preload("res://shared/series_data.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[SGHY] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=10
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false); b._run_over=false
	for id in ["ip_sg_c1","ip_sg_c2","ip_sg_c3","ip_hy_c1"]:
		b._card_db[id]=SD.card_entry(id)
	var atk0=float(b._stats["atk"]); var hp0=float(b._stats["hp"])
	b._add_card("ip_sg_c1"); b._add_card("ip_sg_c2"); b._add_card("ip_sg_c3")
	_check("SG 三卡占格", b._cards.size()==3)
	_check("SG 组合加成生效", float(b._stats["atk"]) > atk0 and float(b._stats["hp"]) > hp0)
	b._add_card("ip_hy_c1")
	var atk1=float(b._stats["atk"])
	_check("HY 影分身标记", b._proto_hy_clone)
	b._proto_hy_last_wave = 0
	b._core.wave=2; b._proto_tick()
	_check("新波影分身+2", is_equal_approx(float(b._stats["atk"]), atk1+2.0))
	var atk2=float(b._stats["atk"])
	b._proto_tick(); _check("同波不重复", is_equal_approx(float(b._stats["atk"]), atk2))
	b._core.wave=3; b._proto_tick(); _check("第二波+2", is_equal_approx(float(b._stats["atk"]), atk2+2.0))
	b._core.wave=4; b._proto_tick(); _check("第三波+2", is_equal_approx(float(b._stats["atk"]), atk2+4.0))
	b._core.wave=5; b._proto_tick(); _check("三次上限", is_equal_approx(float(b._stats["atk"]), atk2+4.0))
	print("[SGHY] atk0=%f atk1=%f final=%f sg=%d uses=%d" % [atk0,atk1,float(b._stats["atk"]),b._proto_sg_parts.size(),b._proto_hy_uses])
	print("PASS: sg/hy" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[SGHY] PASS " if ok else "[SGHY] FAIL ")+n); if not ok: fails.append(n)
