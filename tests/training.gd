extends SceneTree
const Model=preload("res://game/domain/model/types.gd")
## Barracks cards must consume the paid order and finish as real soldiers.
const Game=preload("res://game/match.gd")
var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func count_content(t:Model.Team,id:String)->int:
	var n:=0
	for u in t.people:
		if str(u.content_id)==id and not u.away:n+=1
	return n

func _initialize():
	var g=Game.new(0,9911,0,0)
	var t=g.teams[0]
	t.age=3
	t.level=3
	t.res=[999,999,999,999]
	t.worker_auto=false
	var civilian_limit=g.economy.civilian_cap(t)
	var military_limit=g.economy.military_cap(t)
	var house_count=g.economy.count(t,"house")
	var extra=g.construction.make(t,"house",Vector2i(8,1),true)
	check(g.economy.civilian_cap(t)==civilian_limit+5,"house adds five civilian capacity")
	check(g.economy.military_cap(t)==military_limit+5,"house adds five military capacity")
	check(g.economy.civilian_cap(t)-civilian_limit==g.economy.military_cap(t)-military_limit,"capacity increments stay separate")
	check(g.economy.count(t,"house")==house_count+1,"capacity test house completes")
	check(g.economy.unit_supply_for(t,"human_knight")==2,"V2 knight uses its defined military supply")
	for id in ["human_spearman","human_shieldguard","human_knight"]:
		var before=count_content(t,id)
		var villagers_before=t.villagers
		check(g.session.order(t.id,id,0,0,true).text=="","queue "+id)
		check(t.train_queue.size()+t.trains.size()>0,"queue has active job "+id)
		check(t.villagers==villagers_before,"training keeps civilian population")
		for i in 160:g.step()
		check(t.villagers==villagers_before,"completion keeps civilian population")
		check(count_content(t,id)>before,"completed soldier "+id)
	check(t.train_queue.is_empty() and t.trains.is_empty(),"all barracks jobs finish")
	# Queue cancellation works for both a running camp job and a paid order
	# waiting behind it, and returns both production costs.
	t.res=[999,999,999,999]
	var cancel_start:Array=t.res.duplicate()
	check(g.session.order(t.id,"human_spearman",0,0,true).text=="","queue cancellable active job")
	check(g.session.order(t.id,"human_shieldguard",0,0,true).text=="","queue cancellable waiting job")
	check(t.trains.size()==1 and t.train_queue.size()==1,"active and waiting jobs visible")
	check(g.session.order(t.id,"cancel_train",1).text=="","cancel waiting production")
	check(t.trains.size()==1 and t.train_queue.is_empty(),"waiting production removed")
	check(g.session.order(t.id,"cancel_train",0).text=="","cancel active production")
	check(t.trains.is_empty(),"active production removed")
	check(t.res==cancel_start,"cancelled production refunded")
	print("TRAINING ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
