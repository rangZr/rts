extends SceneTree
## Every race exposes the same two-choice-per-age landmark flow. Missing art
## must still resolve to the shared house model.
const Game=preload("res://game/match.gd")
const R=preload("res://game/rules.gd")
const Content=preload("res://game/content_registry.gd")
var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	for race in 4:
		var g=Game.new(0,6200+race,0,race)
		var t=g.teams[0]
		t.res=[999,999,999,999]
		var race_def=Content.RACES[race]
		for unit_id in race_def.roster:
			var unit_def=Content.get_unit_def(str(unit_id))
			check(unit_def!=null and str(unit_def.name)!="","unit has unique label "+str(unit_id))
			check(g.unit_label(t,str(unit_id))==str(unit_def.name),"HUD unit label resolves content id "+str(unit_id))
			check(Content.unit_description(str(unit_id))!="","unit has description "+str(unit_id))
		var keys:Array=R.RACE_LANDMARK_KEYS[race]
		check(keys.size()==4,"four landmark cards race "+str(race))
		for key in keys:
			var definition=Content.get_landmark_def(key)
			check(definition!=null and int(definition.race)==race,"landmark definition race "+key)
			check(str(R.MODEL.get(key,""))=="house1","landmark uses house fallback "+key)
		check(g.can(t,keys[0])=="","age II landmark available race "+str(race))
		check(g.command(t,keys[0])=="","age II landmark starts race "+str(race))
		check(t.landmark_build==keys[0],"age II landmark queued race "+str(race))
		if race==3:check(t.underground_queue.size()>0,"undead landmark uses underground build")
		for i in 400:g.step()
		check(t.landmarks.get(keys[0],{}).get("state","")=="completed","age II landmark completes race "+str(race))
		check(t.age==2,"age advances after landmark race "+str(race))
		if race!=0:check(t.level>=2,"legacy progression advances after landmark race "+str(race))
		check(g.can(t,keys[2])=="","age III landmark available race "+str(race))
		check(g.command(t,keys[2])=="","age III landmark starts race "+str(race))
	print("LANDMARKS ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
