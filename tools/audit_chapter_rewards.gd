extends SceneTree
const CL:=preload("res://shared/chapter_levels.gd")
func _initialize():
	var t={"shards":0,"forge_mat":0,"curio_shards":0,"silver":0}
	for lvl in range(1,11):
		var r:Dictionary=CL.clear_rewards(2,lvl)
		for k in t: t[k]+=int(r.get(k,0))
	print("[CH_REW] ",JSON.stringify(t))
	if t["shards"]==26 and t["forge_mat"]==26 and t["curio_shards"]==13 and t["silver"]==650:
		print("PASS: chapter rewards")
		quit(0)
	else:
		print("FAIL: chapter rewards")
		quit(1)
