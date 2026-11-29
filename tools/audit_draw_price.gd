extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[DRAW_PRICE] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=1
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false)
	b._pool=["hp_0_0"]
	var costs:=[]
	for i in 6:
		b._draw_paid=false; b._draw_paid_count=i; b._crystal=1000
		b._show_draw(true)
		costs.append(1000-int(b._crystal))
		b._show_draw(false)
	var expect:=[20,21,22,23,24,25]
	_check("阶梯 20/21/22/23/24/25", costs==expect)
	# 已付费重开不重复扣
	b._draw_paid=false; b._draw_paid_count=0; b._crystal=1000
	b._show_draw(true); var after:int=b._crystal
	b._show_draw(true); b._show_draw(false); b._show_draw(true)
	_check("重开不重复扣", int(b._crystal)==after)
	# 面板下一手文案
	b._show_draw(false)
	b._draw_paid=false; b._draw_paid_count=1; b._crystal=1000
	b._show_draw(true)
	var txt: String = str(b._draw_view.charge_lb.text) if b._draw_view != null and b._draw_view.charge_lb != null else ""
	_check("面板显示下一手 22", txt.contains("下一手 22"))
	var out:={"costs":costs,"expect":expect,"panel":txt}
	var f:=FileAccess.open("user://draw_price.json",FileAccess.WRITE); if f: f.store_string(JSON.stringify(out,"  ")); f.close()
	print("[DRAW_PRICE] costs="+str(costs)+" panel="+txt)
	print("PASS: draw price" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[DRAW_PRICE] PASS " if ok else "[DRAW_PRICE] FAIL ")+n); if not ok: fails.append(n)
