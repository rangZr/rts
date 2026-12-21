extends SceneTree
## Keep map determinism coverage and exercise the removal at the public order boundary.
const Game=preload("res://game/match.gd")
const Catalog=preload("res://game/content/catalog.gd")
const R=preload("res://game/rules.gd")
var failures:=0
var checks:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func free_site(game,t):
	for y in range(-6,7):
		for x in range(-7,8):
			var cell=Vector2i(x,y)
			if game.construction.check_site(t,"farm",cell)=="":return cell
	return null

func snapshot(game,t):
	var cells=[]
	for y in range(-6,7):
		for x in range(-8,9):
			cells.append(game.movement.walkable(t,Vector2i(x,y)))
	return [game.fingerprint(),game.rng.state,game.serial,t.res.duplicate(),t.villagers,
		t.occupied.duplicate(),t.buildings.duplicate(),t.count.duplicate(),game.lookup.duplicate(),
		t.tree_queue.duplicate(),t.underground_queue.duplicate(),t.queue_snapshot(),cells,
		t.people.map(func(u):return [u.id,u.cmd,u.task,u.target,u.path.duplicate()])]

func rejected(game,t):
	for key in ["wanderers","recruit","minion_time"]:
		check(not (key in t),"no team field "+key)
	for b in t.buildings:
		for key in ["gate","auto_gate","open","passage_until","wall_axis"]:
			check(not (key in b),"no building field "+key)
	check(t.people.all(func(u):return not ("gate" in u)),"no unit gate timers")
	var before=snapshot(game,t)
	var site=free_site(game,t)
	check(site!=null,"found buildable farm tile")
	if site==null:return
	check(game.construction.check_site(t,"wall",site)!="","no wall placement preview")
	check(game.construction.build(t,"wall",site)!="","no direct construction of undefined buildings")
	for key in ["wall","gate","gate_toggle","gate_auto","wanderer","recruit","城墙","城门","流民"]:
		var result=game.session.order(t.id,key,t.buildings[0].id,0)
		check(result.code==&"unknown_content","unknown order "+key)
	for key in ["wall~-2~0~1~0","wall~8~2~8~2","wall~0~0~0~999999","gate~2","recruit~1"]:
		check(game.session.order(t.id,key).code==&"invalid_group","rejected group "+key)
	check(snapshot(game,t)==before,"resources, RNG, paths, queues and units unchanged "+str(t.race))

func footprint(game,t):
	var cell=free_site(game,t)
	if cell==null:
		check(false,"no farm location")
		return
	var origin=game.cell(t.id,t.lord.p)
	var result=game.session.order(t.id,"farm",cell.x,cell.y)
	check(result.ok,"normal farm order "+str(t.race))
	if not result.ok:return
	var farm=t.buildings.back()
	check(farm.kind=="farm" and farm.build<1.0,"normal foundation")
	var other=game.teams[(t.id+1)%4]
	var size=R.area("farm")
	for x in size.x:
		for y in size.y:
			var q=cell+Vector2i(x,y)
			var foreign=game.absolute(t.id,q)-game.absolute(other.id,Vector2i.ZERO)
			check(t.occupied.get(q)==farm and not game.movement.walkable(t,q),"entire site reserved")
			check(not game.movement.walkable(other,foreign),"same obstruction for opposing team")
	var approach=game.movement.near_tile(t,cell,t.lord.p)
	check(approach!=cell and game.movement.walkable(t,approach),"accessible adjacent destination")
	check(not game.movement.get_path(t,origin,approach).is_empty(),"reachable from lord")
	game.combat.damage_building(t,farm,farm.hp)
	for x in size.x:
		for y in size.y:
			var q=cell+Vector2i(x,y)
			check(not t.occupied.has(q) and game.movement.walkable(t,q),"destruction releases footprint")

func _initialize():
	var a=Game.new(0,17,0)
	var b=Game.new(0,17,0)
	var c=Game.new(0,18,0)
	check(a.field.map_seed==b.field.map_seed,"same seed recorded")
	check(a.posts[0].p==b.posts[0].p,"same seed site layout")
	check(a.field.trees.size()==b.field.trees.size(),"same seed tree count")
	check(a.posts[0].p!=c.posts[0].p or a.field.trees.size()!=c.field.trees.size(),"different seed changes dressing")
	for key in ["wall","gate","wanderer","recruit"]:
		check(Catalog.get_building_def(key)==null and Catalog.get_unit_def(key)==null,"definition removed "+key)
	for method in ["wall_tiles","check_wall","wall_accessible","build_wall","make_gate","toggle_gate","toggle_gate_auto","update_gates"]:
		check(not a.construction.has_method(method),"removed method "+method)
	check(not ("occupied_all" in a) and not a.setup.has_method("add_wanderer"),"removed global index and spawn path")
	a.humans=15
	b.humans=15
	c.humans=15
	for t in a.teams:rejected(a,t)
	for i in 500:
		a.step()
		b.step()
		if i%50==49:
			check(a.rng.state==b.rng.state and a.fingerprint()==b.fingerprint(),"no delayed effect "+str(i+1))
	for t in c.teams:footprint(c,t)
	print("REMOVAL ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
