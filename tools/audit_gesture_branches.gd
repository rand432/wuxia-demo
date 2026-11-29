extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const Battle:=preload("res://kushou/battle_ui.tscn")
const LS:=preload("res://shared/level_state.gd")
var b=null
var fails:Array[String]=[]
var hit:int=0
var slash:int=0
func _initialize():
	var e:=Iso.verify(); if e!="": print("[GESTURE] REJECT "+e); quit(2); return
	LS.ensure_loaded(); LS.current_level=10
	b=Battle.instantiate(); root.add_child(b); call_deferred("_run")
func _setup():
	if b._tut!=null: b._tut.cancel(); b._tut.queue_free(); b.set("_tut",null)
	b.set_process(false); b._core.set_process(false)
	b._core.intro_wait=0.0; b._core.running=true
	b._core.hero["hp"]=99999.0; b._core.hero["hp_max"]=99999.0
	b._core.hero_pos=Vector2(352,576)
	b._core.foes.clear(); b._core.clear_enemy_attacks()
	b._core._hero_cd=0.0; b._core._hero_pending_t=-1.0; b._core._hero_pending={}
	hit=0; slash=0
	if not b._core.hero_foe_hit.is_connected(_on_hit): b._core.hero_foe_hit.connect(_on_hit)
	if not b._core.hero_gesture_slash.is_connected(_on_slash): b._core.hero_gesture_slash.connect(_on_slash)
func _spawn(x:float,y:float,hp:=5000.0):
	var f:Dictionary=b._core._spawn_foe("normal",1.0,1.0)
	f["x"]=x; f["y"]=y; f["hp"]=hp; f["hp_max"]=hp; f["still"]=true; f["stop"]=0.0
	return f
func _on_hit(_f,_d,_c,_h): hit+=1
func _on_slash(_a,_d,_s): slash+=1
func _run():
	_setup()
	# 空挥
	b._core.tap_at(Vector2(150,400))
	_check("空处一次手势一次刀光", slash==1 and hit==0)
	# 近怪
	_setup(); var near=_spawn(352,516)
	b._core.tap_at(Vector2(352,500))
	_check("点近怪进入起手", b._core._hero_cd>0.0 and not b._core._hero_pending.is_empty())
	_step(25)
	_check("点近怪结算一次", hit==1)
	# 双击不追加
	_setup(); near=_spawn(352,516)
	b._core.tap_at(Vector2(352,500)); b._core.tap_at(Vector2(352,500)); _step(25)
	_check("双击只结算一次", hit==1)
	# 远怪只集火
	_setup(); var far=_spawn(352,360)
	b._core.tap_at(Vector2(352,350))
	_check("远怪保留集火", is_same(b._core._order_foe,far) and hit==0)
	# 滑过两只近怪只取路径先到的一只
	_setup(); var a=_spawn(300,520); var c=_spawn(410,520)
	var hp_a=float(a["hp"]); var hp_c=float(c["hp"])
	b._core.tap_at(Vector2(450,520), Vector2(270,520))
	_step(25)
	_check("滑过双目标只命中一只", hit==1 and (float(a["hp"])<hp_a) != (float(c["hp"])<hp_c))
	# 弹窗阻挡
	_setup(); b._draw_paid=false; b._draw_paid_count=0; b._crystal=999; b._pool=["hp_0_0"]; b._show_draw(true)
	var allowed:bool=b._field_input_allowed()
	b._show_draw(false)
	_check("抽卡弹窗时战场输入关闭", not allowed)
	# 目标死亡
	_setup(); near=_spawn(352,516,1.0)
	b._core.tap_at(Vector2(352,500))
	b._core._kill_foe(near)
	_step(25)
	_check("起手后目标死亡不结算", hit==0)
	print("[GESTURE] hit=%d slash=%d" % [hit,slash])
	print("PASS: gesture branches" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _step(n:int):
	for i in n: b._core._process(1.0/60.0)
func _check(n:String,ok:bool):
	print(("[GESTURE] PASS " if ok else "[GESTURE] FAIL ")+n); if not ok: fails.append(n)
