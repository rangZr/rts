extends SceneTree

const Game=preload("res://game/match.gd")

var failures:=0
var checks:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	var g=Game.new(0,9834,0,3)
	var t=g.teams[0]
	t.res=[999,999,999,999]
	var err=g.session.order(0,"house",8,2).text
	check(err=="","undead building command accepted "+err)
	var sites=t.buildings.filter(func(b):return b.kind=="house" and b.build<1.0)
	check(sites.size()==1,"undead house foundation created")
	if not sites.is_empty():
		var site=sites[0]
		check(site.builder==0,"undead foundation has no farmer builder")
		check(t.underground_queue.size()==1,"undead foundation queued underground")
		for u in t.people:
			if u.kind=="worker":check(u.task!="build","undead worker never assigned construction")
		for i in 220:g.step()
		check(site.build>=1.0,"undead foundation auto completed")
		check(t.underground_queue.is_empty(),"undead construction queue cleared")
		check(g.economy.count(t,"house")>=1,"undead completed building counted")
	var queue_before:int=t.underground_queue.size()
	var before=t.res.duplicate()
	check(g.session.order(0,"wall~0~0~1~0").code==&"invalid_group","no underground wall order")
	check(t.underground_queue.size()==queue_before and t.res==before,"no underground cost or queue slot")
	var cell=null
	for x in range(-9,10):
		for y in range(-6,7):
			var candidate=Vector2i(x,y)
			if g.construction.check_site(t,"farm",candidate)=="":
				cell=candidate
				break
		if cell!=null:break
	check(cell!=null,"second legal site")
	if cell!=null:
		var count_before=g.economy.count(t,"farm")
		var result=g.session.order(t.id,"farm",cell.x,cell.y)
		check(result.ok,"undead farm accepted "+result.text)
		var farm=t.buildings.back()
		check(t.underground_queue.size()==queue_before+1 and farm.kind=="farm","farm queued underground")
		check(farm.builder==0 and not t.people.any(func(u):return u.task=="build"),"no farmer assigned")
		for i in 220:g.step()
		check(farm.build>=1.0 and t.underground_queue.is_empty(),"farm completes underground")
		check(g.economy.count(t,"farm")==count_before+1,"completed farm counted once")
	print("UNDEAD BUILD ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
