extends SceneTree
const Visuals=preload("res://game/content/visuals.gd")
const Game=preload("res://game/match.gd")
const Catalog=preload("res://game/content/catalog.gd")
const Rules=preload("res://game/rules.gd")
var failures:=0
func check(ok:bool,msg:String):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
func _initialize():
	var g=Game.new(0,8842,0,0)
	var t=g.teams[0]
	t.level=3
	t.age=3
	t.res=[999,999,999,999]
	g.construction.make(t,"school",Vector2i(4,1),true)
	# Reserve enough military capacity for the full eight-unit definition pass.
	# Each added house contributes five military slots independently of workers.
	g.construction.make(t,"house",Vector2i(8,1),true)
	g.construction.make(t,"house",Vector2i(8,3),true)
	var ids={}
	for id in Catalog.roster(0):
		check(not ids.has(id),"unique human unit id "+id)
		ids[id]=true
		check(g.session.order(t.id,id,0,0,true).text=="","human definition can train "+id)
	check(ids.size()==8,"eight human definitions")
	check(t.train_queue.size()>0,"human units entered production queue")
	# Landmark progression is sequential. The unit-definition checks above use
	# the final age, then the landmark checks restart from age I.
	t.age=1
	t.res=[999,999,999,999]
	check(g.session.order(t.id,"human_ironworks",0,0,true).text=="","reserve age II landmark")
	var ironworks=t.buildings.filter(func(b):return b.kind=="human_ironworks")
	check(ironworks.size()==1,"landmark creates an entity building")
	check(ironworks[0].build<1.0 and ironworks[0].builder!=0,"landmark has a construction worker")
	check(Visuals.building_sheet("human_ironworks",0)=="0/house1","landmark uses house fallback model")
	check(t.landmarks.human_ironworks.building_id==ironworks[0].id,"landmark binds its entity id")
	check(g.session.order(t.id,"human_knight_order",0,0,true).text!="","lock alternate age II landmark")
	for i in 220:g.step()
	check(t.age==2 and t.landmarks.human_ironworks.state=="completed","complete age II landmark")
	t.res=[999,999,999,999]
	check(g.session.order(t.id,"human_royal_court",0,0,true).text=="","reserve age III landmark")
	for i in 220:g.step()
	check(t.age==3 and t.landmarks.human_royal_court.state=="completed","complete age III landmark")
	print("V2 HUMAN ",18," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
