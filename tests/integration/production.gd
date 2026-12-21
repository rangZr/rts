extends SceneTree
const Game=preload("res://game/match.gd")
const Catalog=preload("res://game/content/catalog.gd")
var failures=0

func check(value: bool, label: String):
	if not value:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	for race in 4:
		var g=Game.new(1,1486+race,0,race)
		var t=g.teams[0]
		t.worker_auto=false
		t.res=[999,999,999,999]
		var id=Catalog.roster(race,"camp")[0]
		var unit=Catalog.get_unit_def(id)
		var card=g.session.view.production_card(0,id)
		check(card.building==Catalog.get_building_def("camp").name and card.time==unit.train_time,"definition "+id)
		var n=t.people.size()
		check(g.session.order(0,id).ok and t.trains[0].content_id==id,"queue "+id)
		for i in unit.train_time*20+1:g.step()
		check(t.people.size()>n and t.people.back().content_id==id,"spawn "+id)
		t.level=3
		t.age=3
		check(g.session.order(0,Catalog.roster(race,"school")[0]).code==&"building_required","needs school")
		t.res=[0,0,0,0]
		check(g.session.order(0,id).code==&"insufficient_resources","unpaid "+id)
		t.res=[999,999,999,999]
		for j in 4:g.construction.make(t,"house",Vector2i(-9+j*2,5),true)
		var funds=t.res.duplicate()
		for j in 8:check(g.session.order(0,id).ok,"queue %d "%j+id)
		check(g.session.order(0,id).code==&"queue_full","limit "+id)
		for j in range(7,-1,-1):check(g.session.order(0,"cancel_train",j).ok,"cancel "+id)
		check(t.res==funds and t.trains.is_empty() and t.train_queue.is_empty(),"refund "+id)
	print("PRODUCTION four races, ",failures," failures")
	quit(int(failures>0))
