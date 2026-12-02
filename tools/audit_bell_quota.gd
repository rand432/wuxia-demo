extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
var b=null
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[BELL] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=1
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _run():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false)
	var c=b._core
	c.set_wave(1)
	var q0:int=c._wave_quota
	var hp0:float=c._foe_hp()
	var atk0:float=c._foe_atk()
	c.add_wave_extra_pct(20.0)
	_check("当前波定额 +20%", c._wave_quota == q0 + 2)
	_check("不加血量", is_equal_approx(c._foe_hp(), hp0))
	_check("不加攻击", is_equal_approx(c._foe_atk(), atk0))
	_check("不加难度倍率", is_equal_approx(c.foe_mul,1.0))
	c.wave_stage_adjustment = 0
	c.wave = 18
	c._last_quota_wave = -1
	c.wave_reset_quota()
	var base18:int=c._wave_quota_for(18)
	_check("第18波按基础百分比", c._wave_quota == base18 + int(round(base18*0.2)))
	var out:={"q1":q0,"hp0":hp0,"atk0":atk0,"q2":c._wave_quota}
	var f:=FileAccess.open("user://bell_quota.json",FileAccess.WRITE); if f: f.store_string(JSON.stringify(out,"  ")); f.close()
	print("[BELL] q1=%d q2=%d hp=%f atk=%f mul=%f" % [q0,c._wave_quota,hp0,atk0,c.foe_mul])
	print("PASS: bell quota" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[BELL] PASS " if ok else "[BELL] FAIL ")+n); if not ok: fails.append(n)
