extends SceneTree
## Checkpoints only contain stable simulation values. No node or object identities.
const Game = preload("res://game/match.gd")
const BASELINE = "res://tests/golden/v060_workers.json"
const LAND_ECONOMY = "res://tests/golden/economy_land_workers.json"
const BASELINE_HASH = "561b541f650422cfcaaeee965850cc19dba84bb3f8ccc7433102c4436f710351"
const LAND_HASH = "f04b9c1610e9641a78799476bf94e32468540c6b89af450e00a960b0996f2385"
const CHECKPOINTS = [1, 30, 101, 241, 500, 1000, 2000, 4000]

func digest(values: Array) -> String:
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(values))
	return ctx.finish().hex_encode()

func snapshot(g, commands: Array) -> Dictionary:
	var units = []
	var buildings = []
	var economy = []
	var queues = []
	var objectives = []
	var flight = []
	for t in g.teams:
		economy.append([t.id,t.race,t.res,t.soul,t.mana,t.age,t.level,t.army,t.villagers,t.score,
			t.hero_xp,t.hero_level,t.tech,t.landmark_snapshot(),t.landmark_choice,t.items,t.cool,t.hero_cool,
			t.upkeep_remainder,t.worker_timer,t.worker_auto,t.party,t.flag,t.ai_timer,t.hero_boost,t.hero_shield])
		for u in t.people:
			units.append([u.id,u.team,u.kind,u.content_id,u.p,u.hp,u.max,u.cmd,u.mark,u.foe,
				u.anchor,u.dest,u.path,u.walk,u.stance,u.away,u.cool,u.revive,u.task,u.labor,
				u.work,u.cargo,u.hurt,u.anim,u.anim_time,u.face,u.next,u.target,u.slot])
		for b in t.buildings:
			# The historical snapshot stores four passage fields before rally.
			# Non-wall buildings always had these values. Keep the wire positions
			# here only, so the previously recorded building hashes remain usable.
			buildings.append([b.id,b.team,b.kind,b.tile,b.p,b.hp,b.max,b.build,b.charge,b.repair,
				b.field,b.builder,b.cool,b.ruin,false,false,false,0.0,b.rally])
		var jobs = []
		for a in t.trains: jobs.append([a.role,a.building_id,a.remain,a.summon])
		for a in t.train_queue: jobs.append([a.role,a.summon])
		for a in t.tree_queue: jobs.append([a.b.id,a.remain,a.stage])
		for a in t.underground_queue: jobs.append([a.b.id,a.remain])
		queues.append([t.id,jobs,t.landmark_build,t.research_snapshot(),t.queue_snapshot()])
	for s in g.posts:
		objectives.append([s.id,s.kind,s.p,s.team,s.progress,s.contender,s.units,s.contested,
			s.reward,s.charge,s.guards_left,s.guard_hp,s.cleanup])
	for m in g.monsters:
		units.append([m.id,m.kind,m.team,m.p,m.hp,m.age,m.warn])
	for s in g.shots:
		flight.append([s.id,s.kind,s.team,s.p,s.end,s.pow,s.born,s.due,s.age])
	return {
		"tick":str(g.turn), "rng":str(g.rng.state), "commands":digest(commands),
		"units":digest(units), "buildings":digest(buildings), "queues":digest(queues),
		"economy":digest(economy), "objectives":digest(objectives), "shots":digest(flight),
		"battle":digest([g.boss,g.phase,g.priority,g.serial,g.lethal,g.wave_index]),
		"winner":str(g.winner)
	}

func replay(mode: int, seed_value: int, limit: int) -> Array:
	var g = Game.new(mode,seed_value,0,0)
	var checkpoints = []
	var commands = []
	var orders = {
		0:[[0,"party",-1,0],[0,"human_spearman",0,0],[0,"human_gunner",0,0]],
		2:[[0,"bolt",6,-2],[0,"cancel_train",1,0]],
		31:[[0,"march~"+str(g.teams[0].lord.id),-1680,-1680]],
		84:[[0,"hold~"+str(g.teams[0].lord.id),0,0]],
		160:[[0,"thunder",0,0],[0,"meteor",0,0]],
		400:[[0,"human_shieldguard",0,0]]
	}
	if mode==1:
		g.humans=15
		orders[0].append_array([[1,"legacy_elf_bow",0,0],[2,"legacy_orc_sword",0,0],[3,"legacy_undead_spear",0,0]])
	for i in limit:
		for order in orders.get(i,[]):
			var result=g.session.order(order[0],order[1],order[2],order[3])
			commands.append([i,commands.size(),order,result.ok])
		g.step()
		if g.turn in CHECKPOINTS or g.winner>=0 or g.turn==limit:
			checkpoints.append(snapshot(g,commands))
		if g.winner>=0:break
	return checkpoints

func _initialize():
	var actual = {"economy":replay(1,7711,500),"simulation":replay(0,9911,1000),"finale":replay(2,81523,5800)}
	var encoded = JSON.stringify(actual,"\t",true)+"\n"
	var file = FileAccess.open("res://artifacts/golden-actual.json",FileAccess.WRITE)
	file.store_string(encoded)
	file.close()
	if actual.finale.back().winner=="-1":
		printerr("FAIL no terminal winner")
		quit(1)
		return
	# These references freeze the current four-race worker rules. Never write either file.
	if FileAccess.get_sha256(BASELINE)!=BASELINE_HASH or FileAccess.get_sha256(LAND_ECONOMY)!=LAND_HASH:
		printerr("FAIL missing or changed Golden reference")
		quit(1)
		return
	var original = JSON.parse_string(FileAccess.get_file_as_string(BASELINE))
	var land = JSON.parse_string(FileAccess.get_file_as_string(LAND_ECONOMY))
	var expected = {"simulation":original.simulation,"finale":original.finale,"economy":land}
	if actual!=expected:
		for scenario in actual:
			var saved=expected.get(scenario,[])
			if saved.size()!=actual[scenario].size():
				printerr("FAIL ",scenario," checkpoint count ",actual[scenario].size()," expected ",saved.size())
			for i in actual[scenario].size():
				var point=actual[scenario][i]
				for key in point:
					if i>=saved.size() or point[key]!=saved[i].get(key):
						printerr("FAIL ",scenario," tick ",point.tick," ",key," ",point[key])
		quit(1)
		return
	print("Matched v060 simulation + finale ",original.simulation.size()+original.finale.size(),", economy_land ",land.size())
	print("GOLDEN ",encoded.sha256_text()," terminal ",actual.finale.back().tick," winner ",actual.finale.back().winner)
	quit(0)
