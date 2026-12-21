extends SceneTree
## Deterministic objective, pathing, territory and visibility regression.
const Game=preload("res://game/match.gd")
const V=preload("res://game/domain/world/terrain_map.gd")
const R=preload("res://game/rules.gd")
var failures=0
var done=0

func check(ok:bool,topic:String):
	done+=1
	if not ok:
		printerr("FAIL ",topic)
		failures+=1

func _initialize():
	var g=Game.new(0,17)
	var m=g.field
	g.humans=15
	check(g.posts.size()==22 and m.paths.grid.region.size==Vector2i(128,128),"map dimensions and expanded sites")
	check(m.bridges.size()==160,"four bridges")
	var t=g.teams[0]
	var site=g.posts[0]
	var blue=g.combat.troops_of(t)
	var red=g.combat.troops_of(g.teams[1])
	# Interest points use real neutral combat entities. They must be targetable,
	# able to damage a nearby soldier, and clear before occupation begins.
	var battle=Game.new(0,19)
	var guarded=battle.posts.filter(func(s):return s.guards_left>0)[0]
	var guardians=battle.monsters.filter(func(m):return m.guardian and m.post_id==guarded.id)
	check(guarded.guards_left>0 and guardians.size()==guarded.guards_left,"interest point spawns guardian entities")
	var defender=battle.teams[0].people.filter(func(u):return u.kind in R.TROOPS)[0]
	defender.p=guarded.p+Vector2(58,0)
	defender.cmd="hold"
	defender.stance=0
	var defender_hp=defender.hp
	for i in 40:battle.objective.objectives(R.STEP)
	check(defender.hp<defender_hp,"guardian attacks nearby soldier")
	var guardian_hp=guardians[0].hp
	battle.combat.hit(guardians[0],20,0)
	check(guardians[0].hp<guardian_hp,"soldier damage reaches guardian")
	for guardian in battle.monsters.duplicate():
		if guardian.guardian and guardian.post_id==guarded.id:battle.combat.hit(guardian,9999,0)
	check(guarded.guards_left==0 and guarded.cleanup==5.0 and battle.monsters.filter(func(m):return m.guardian and m.post_id==guarded.id).is_empty(),"guardian camp enters cleanup after clear")
	for i in 100:battle.objective.objectives(R.STEP)
	check(guarded.cleanup<=0.001,"guardian camp cleanup expires")
	for team in g.teams:
		var soldiers=g.combat.troops_of(team)
		for post in g.posts:
			g.movement.send(team,soldiers,"capture",post.p,post)
			for u in soldiers:
				var valid=not u.path.is_empty() and u.path[-1].distance_to(post.p)<=V.RADIUS
				for q in u.path:
					if not m.paths.open_tile(V.tile(q)):valid=false
				check(valid,"path from seat %d to %s %d for unit %d"%[team.id,post.kind,post.id,u.id])
		g.movement.send(team,soldiers,"boss",Vector2.ZERO)
		for u in soldiers:
			check(not u.path.is_empty() and u.path[-1].length()<885,"attackable lakeshore")
	var out=g.cell(0,site.p+Vector2(260,168))
	check(g.construction.check_site(t,"outpost",out)!="","neutral territory")
	check(g.session.order(0,"capture~"+str(t.lord.id),site.id,0).text!="","rider cannot capture solo")
	check(g.session.order(0,"capture~"+str(red[0].id),site.id,0).text!="","enemy cannot be ordered")
	check(not m.fog.visible(site.p) and m.fog.visible(t.base) and not m.fog.visible(g.bases[1]),"fog initial")
	var unit=blue[0]
	unit.p=site.p+Vector2(98,0)
	for i in 80:g.objective.objectives(R.STEP)
	var progress=site.progress
	check(is_equal_approx(progress,4.0/15.0),"one soldier rate")
	red[0].p=site.p-Vector2(95,0)
	for i in 60:g.objective.objectives(R.STEP)
	check(site.contested and site.progress==progress and site.team==-1,"stand-off freezes occupation")
	red[0].p=g.bases[1]
	blue[1].p=site.p+Vector2(0,122)
	blue[2].p=site.p+Vector2(0,-108)
	for i in 80:g.objective.objectives(R.STEP)
	check(site.team==0,"three soldiers accelerate capture")
	var prev=t.res.duplicate()
	for i in 120:g.objective.objectives(R.STEP)
	check(t.res[0]==prev[0]+5 and t.res[2]==prev[2]+3,"mine income")
	check(g.construction.build(t,"outpost",out)=="","frontline outpost")
	var b=t.buildings[-1]
	var worker=g.lookup.get(b.builder)
	check(worker!=null and worker.path.size()>4,"real construction route")
	for i in 6:g.economy.worker(t,worker,R.STEP)
	check(b.build==0.0,"no construction from home")
	for i in 900:
		g.economy.worker(t,worker,R.STEP)
		if b.build>=1:break
	check(b.build==1 and b.p.distance_to(worker.p)<180,"on-site construction")
	var scout=g.posts[6]
	scout.team=0
	m.fog.reveal(t,false,1)
	check(m.fog.visible(scout.p+Vector2(960,0)),"watchtower scouting")
	scout.team=-1
	m.fog.reveal(t,false,2)
	var hist=V.tile(scout.p+Vector2(960,0))+Vector2i(64,64)
	check(not m.fog.visible(scout.p+Vector2(960,0)) and m.fog.seen[hist.y*128+hist.x]>0,"seen terrain hides current movement")
	for v in blue:v.p=t.base
	red[0].p=site.p-Vector2(95,0)
	for i in 300:g.objective.objectives(R.STEP)
	check(site.team==1,"recapture")
	check(g.construction.check_site(t,"guard",g.cell(0,site.p-Vector2(298,168)))!="","territory lost")
	var mana=t.mana
	g.posts[8].team=0
	for i in 20:g.objective.objectives(R.STEP)
	check(is_equal_approx(t.mana,mana+1.0),"relic income")
	var men=t.army
	g.posts[4].team=0
	for i in 841:g.objective.objectives(R.STEP)
	check(t.army==men+1 and t.people[-1].kind=="raider","camp reinforcement")
	var fort=g.posts[10]
	fort.team=0
	red[0].p=fort.p+Vector2(150,0)
	g.combat.refresh_buckets()
	g.objective.objectives(R.STEP)
	check(g.shots.any(func(s):return s.team==0 and s.enemy!=null and s.enemy.id==red[0].id),"fort shoots approaching enemy")
	g.combat.hit(t.lord,t.lord.max,1)
	check(t.lord.away and not g.combat.can_select(t.lord),"rider wound")
	for i in 401:g.combat.maintain(t,R.STEP)
	check(not t.lord.away and t.lord.p.distance_to(t.base)<160,"rider returns")
	print("GRASS ",done," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
