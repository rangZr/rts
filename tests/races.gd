extends SceneTree
const Game=preload("res://game/match.gd")
const R=preload("res://game/rules.gd")
const Content=preload("res://game/content/catalog.gd")
var failures=0
var checks=0
func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
func _initialize():
	for race in 4:
		var g=Game.new(0,9100+race,0,race)
		var t=g.teams[0]
		check(t.race==race,"race selected "+str(race))
		check(t.lord.race==race,"lord race "+str(race))
		check(t.people.filter(func(u):return u.kind=="worker").size()==(6 if race in [0,2,3] else 0),"worker policy "+str(race))
		var roster_size=8
		var race_def=Content.RACES[race]
		check(race_def.roster.size()==roster_size,"defined roster size "+str(race))
		check(race_def.roster.map(func(id):return Content.get_unit_def(id)).filter(func(def):return def!=null).size()==roster_size,"unique unit definitions "+str(race))
		check(t.people.any(func(u):return u.kind=="sword" and u.attack_tags.size()>0),"unit tags "+str(race))
		check(g.economy.can(t,"market")!="需要领主大厅 2 级" or t.level==1,"tier gate "+str(race))
		for n in 240:g.step()
		if race in [0,2]:check(t.villagers==7,"automatic worker queue "+str(race))
		elif race==3:check(t.villagers==6,"undead keeps human farmer placeholders "+str(race))
		else:check(t.villagers==0,"non-human no farmer queue "+str(race))
		if race==1:check(t.res[1]>55,"non-worker economy "+str(race))
		if race==3:check(t.res[3]==0 and t.villagers==6,"soul economy "+str(race))
	var g=Game.new(0,9200,0,0)
	var post=g.posts[4]
	check(post.guards_left>0,"guardian point starts guarded")
	check(post.progress==0.0,"guarded point cannot progress")
	print("RACES ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
