extends SceneTree
const SD:=preload("res://shared/series_data.gd")
func _initialize():
	var keys:Array=SD.SERIES_CARDS.keys()
	var per:={}
	var own:={}
	var trig:={}
	var risk:={}
	var dups:={}
	var no_series:Array=[]
	var supported={"atk":true,"hp":true,"mp":true,"gold_pct":true,"crystal_pct":true,"crystal_flat":true,"wen_flat":true,"count":true,"coin_count":true,"crystal_count":true,"treasure_pct":true,"boss_pct":true,"kill_pct":true,"exp_pct":true,"def":true}
	var unsupported:Array=[]
	for cid_v in keys:
		var cid:=str(cid_v); var e:Dictionary=SD.card_entry(cid)
		var sid:=str(e.get("series",""))
		per[sid]=int(per.get(sid,0))+1
		var k:=str(e.get("own_key","")); if k!="": own[k]=int(own.get(k,0))+1
		if k!="" and not supported.has(k): unsupported.append(cid+":"+k)
		var t:=str(e.get("trigger","")); if t!="": trig[t]=int(trig.get(t,0))+1
		for rk in (e.get("risk",{}) as Dictionary).keys(): risk[str(rk)]=int(risk.get(str(rk),0))+1
		var sig=k+"|"+str(e.get("own_val",""))+"|"+t+"|"+str(e.get("trigger_val",""))+"|"+str((e.get("risk",{}) as Dictionary))
		if dups.has(sig): dups[sig].append(cid)
		else: dups[sig]=[cid]
	var dup_list:Array=[]
	for sig in dups:
		if (dups[sig] as Array).size()>1: dup_list.append({"sig":sig,"ids":dups[sig]})
	var series_list:Array=[]
	for sid in SD.series_ids():
		var s:Dictionary=SD.series(str(sid))
		series_list.append({"id":str(sid),"name":str(s.get("name","")),"open":int(s.get("open_chapter",0)),"chapters":SD.chapters(str(sid)).size(),"cards":int(per.get(str(sid),0)),"ult":str(s.get("ult_card","")),"dark":str(s.get("dark_card",""))})
	var out:={"series":series_list,"cards":keys.size(),"own":own,"trigger":trig,"risk":risk,"duplicates":dup_list,"unsupported":unsupported}
	var f:=FileAccess.open("user://series_inventory.json",FileAccess.WRITE); if f: f.store_string(JSON.stringify(out,"  ")); f.close()
	print("[SERIES_INV] cards=",keys.size()," series=",series_list.size())
	for s in series_list: print("[SERIES_INV] ",s["id"]," open=",s["open"]," chapters=",s["chapters"]," cards=",s["cards"])
	print("[SERIES_INV] own=",JSON.stringify(own))
	print("[SERIES_INV] trig=",JSON.stringify(trig)," risk=",JSON.stringify(risk))
	print("[SERIES_INV] duplicates=",dup_list.size()," unsupported=",unsupported.size())
	print("PASS: series inventory")
	quit(0)
