extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[BM_TEST] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=6
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false)
	b._kills=1000
	b._bm.open_panel()
	_check("黑市打开且有货", b._bm.stock.size()>0)
	var price:int=int(b._bm._offer_price(0))
	var kills0:int=b._kills
	b._bm._buy(0)
	_check("足额购买扣杀敌", bool(b._bm.stock[0]["sold"]) and b._kills==kills0-price)
	var kills1:int=b._kills
	b._bm._buy(0)
	_check("售罄重复点击不扣", b._kills==kills1)
	b._kills=0
	var sold_before:bool=bool(b._bm.stock[1]["sold"])
	b._bm._buy(1)
	_check("杀敌不足不成交", (not bool(b._bm.stock[1]["sold"])) and b._kills==0)
	# 面板截图动作靠 ui_shot；这里只存事件
	var out:={"price":price,"kills_after":kills1,"stock":b._bm.stock.size(),"sold0":bool(b._bm.stock[0]["sold"])}
	var f:=FileAccess.open("user://bm_probe.json",FileAccess.WRITE); if f: f.store_string(JSON.stringify(out,"  ")); f.close()
	print("[BM_TEST] price=",price," kills_after=",kills1," stock=",b._bm.stock.size())
	print("PASS: black market" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[BM_TEST] PASS " if ok else "[BM_TEST] FAIL ")+n); if not ok: fails.append(n)
