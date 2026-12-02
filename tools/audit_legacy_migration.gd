extends SceneTree
const Iso:=preload("res://tools/test_isolation.gd")
const LS:=preload("res://shared/level_state.gd")
var fails:Array[String]=[]
func _initialize():
	var e:=Iso.verify(); if e!="": print("[LEGACY] REJECT "+e); quit(2); return
	# 写旧版十关档（version=1）
	var cfg:=ConfigFile.new()
	cfg.set_value("levels","version",1)
	cfg.set_value("levels","current",10)
	cfg.set_value("levels","max",10)
	var fc={}
	for i in range(1,11): fc[str(i)]=true
	cfg.set_value("levels","first_clear",fc)
	cfg.set_value("levels","preview",{"lv":10,"crystal":30})
	cfg.set_value("levels","tutorial_done",{"old":true})
	var err:=cfg.save("user://level_state.cfg")
	_check("旧档写入",err==OK)
	LS._loaded=false
	LS.current_level=1; LS.max_unlocked=1; LS.first_clear={}; LS.preview={}
	LS.ensure_loaded()
	_check("current 10→9",int(LS.current_level)==9)
	_check("max 10→9",int(LS.max_unlocked)==9)
	_check("首通键前移且跳过2",bool(LS.first_clear.get("1",false)) and bool(LS.first_clear.get("2",false)) and bool(LS.first_clear.get("9",false)) and not LS.first_clear.has("10"))
	_check("preview lv 10→9",int(LS.preview.get("lv",0))==9)
	_check("v1教学done清空",LS.tutorial_done.is_empty())
	LS.save()
	LS._loaded=false
	LS.ensure_loaded()
	_check("保存后仍为9关",int(LS.current_level)==9 and int(LS.max_unlocked)==9)
	print("[LEGACY] cur=%d max=%d fc=%s preview=%s" % [LS.current_level,LS.max_unlocked,str(LS.first_clear.keys()),str(LS.preview)])
	print("PASS: legacy migration" if fails.is_empty() else "FAIL: "+str(fails))
	quit(0 if fails.is_empty() else 1)
func _check(n:String,ok:bool):
	print(("[LEGACY] PASS " if ok else "[LEGACY] FAIL ")+n); if not ok: fails.append(n)
