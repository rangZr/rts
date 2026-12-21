extends SceneTree
const Game=preload("res://game/match.gd")
const R=preload("res://game/rules.gd")
var failures:=0
var checks:=0
func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
func _initialize():
	var long_game=Game.new(1,404)
	check(long_game.next_wave>=300.0 and long_game.next_arm>=300.0,"long match has five minute development window")
	for i in 100:long_game.step()
	check(long_game.monsters.filter(func(m):return not m.guardian).is_empty(),"long match has no hostile spawn before five minutes")
	var t=long_game.teams[0]
	var fort=long_game.posts.filter(func(s):return s.kind=="fort")[0]
	fort.team=0
	var before_auto=long_game.shots.filter(func(s):return s.kind=="auto").size()
	for i in 30:long_game.objective.objectives(R.STEP)
	check(long_game.shots.filter(func(s):return s.kind=="auto").size()==before_auto,"fort objective does not attack central beast")
	var hall=long_game.economy.first(t,"hall")
	check(t.worker_ring>=0.0 and t.worker_ring<=1.0,"automatic labor ring state")
	var old_workers=t.villagers
	for i in 170:long_game.step()
	check(t.villagers>old_workers,"automatic labor produces worker")
	t.res=[999,999,999,999]
	t.train_queue.clear()
	for i in 6:long_game.session.order(t.id,"sword",0,0,true).text
	check(t.train_queue.size()+t.trains.size()>1,"repeated training clicks create queue")
	var hero=long_game.session.order(t.id,"hero1").text
	check(hero=="" and t.hero_cool.hero1>0,"hero active skill has cooldown")
	check(long_game.session.order(t.id,"hero1").text!="","hero cooldown blocks immediate recast")
	# Every race uses a real production queue. Elves and undead do not borrow
	# farmers, while humans and orcs convert a worker when the slot starts.
	for race in 4:
		var race_game=Game.new(0,4500+race,0,race)
		var race_team=race_game.teams[0]
		race_team.res=[999,999,999,999]
		var before=race_team.army
		check(race_game.session.order(race_team.id,"sword",0,0,true).text=="","queue troop race "+str(race))
		check(race_team.train_queue.size()+race_team.trains.size()==1,"queue entry race "+str(race))
		for j in 100:race_game.step()
		check(race_team.army>before,"queue completes race "+str(race))
	var undead=Game.new(0,4603,0,3)
	var dead_team=undead.teams[0]
	dead_team.tech.arcana=1
	dead_team.soul=30
	check(undead.session.order(dead_team.id,"soulmist",0,0,true).text=="" and dead_team.mist_fields.size()==1,"undead soul mist")
	var victim=undead.teams[1].people.filter(func(u):return u.kind=="sword")[0]
	undead.combat.hit(victim,999,0)
	check(undead.teams[1].corpses.size()==1,"unit death leaves timed corpse")
	for j in 500:undead.step()
	check(undead.teams[1].corpses.is_empty() and dead_team.mist_fields.is_empty(),"corpse and mist expire naturally")
	var shore=Game.new(0,4700)
	check(shore.combat.boss_shore(Vector2(600,0)) and not shore.combat.boss_shore(shore.teams[0].base),"central attacks require shoreline")
	print("ACCEPTANCE ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
