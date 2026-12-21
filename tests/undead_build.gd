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
	var err=g.construction.build(t,"house",Vector2i(8,2))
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
	var wall_tile:=Vector2i(0,0)
	var found_wall:=false
	for x in range(-14,15):
		for y in range(-10,11):
			var candidate:=Vector2i(x,y)
			if g.construction.check_wall(t,[candidate])=="":
				wall_tile=candidate
				found_wall=true
				break
		if found_wall:break
	var wall_err:String=g.construction.build_wall(t,[wall_tile]) if found_wall else "没有空地"
	check(wall_err=="","undead wall command accepted "+wall_err)
	check(t.underground_queue.size()==queue_before+1,"undead wall queued underground")
	for u in t.people:
		if u.kind=="worker":check(u.task!="build","undead wall never assigned construction")
	for i in 220:g.step()
	check(t.buildings.any(func(b):return b.kind=="wall" and b.build>=1.0),"undead wall auto completed")
	print("UNDEAD BUILD ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
