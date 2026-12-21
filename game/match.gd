@tool
extends RefCounted
## Pure simulation. No scene-tree time or renderer callbacks decide damage.
const R = preload("res://game/rules.gd")
const CENTER = Vector2(0,-34)
const Valley=preload("res://game/valley.gd")
const Tactics=preload("res://game/tactics.gd")
const Content=preload("res://game/content/catalog.gd")
const Visuals=preload("res://game/content/visuals.gd")
const Session=preload("res://game/application/battle_session.gd")
const Result=preload("res://game/application/command_result.gd")
var session=Session.new(self)
var economy=preload("res://game/domain/systems/economy_system.gd").new(self)
var production=preload("res://game/domain/systems/production_system.gd").new(self)
var construction=preload("res://game/domain/systems/construction_system.gd").new(self)
var combat=preload("res://game/domain/systems/combat_system.gd").new(self)
var movement=preload("res://game/domain/systems/movement_system.gd").new(self)
var ability=preload("res://game/domain/systems/ability_system.gd").new(self)
var objective=preload("res://game/domain/systems/objective_system.gd").new(self)
var wave=preload("res://game/domain/systems/wave_system.gd").new(self)
var ai=preload("res://game/domain/systems/ai_system.gd").new(self)
var mode:=0
var meadow:=true
var field
var troops=Tactics.new(self)
var lookup={}
var posts=[]
var bases=[]
var occupied_all={}
var map_index:=0
var seed_value:=0
var player_race:=0
var rng:=RandomNumberGenerator.new()
var teams:Array=[]
var shots:Array=[]
var monsters:Array=[]
var effects:Array=[]
var logbook:Array=[]
var notices:Array=[]
var sounds:Array=[]
var elapsed:=0.0
var turn:=0
var phase:=0
var winner:=-1
var lethal:String=""
var boss:=0
var full:=0
var opening_hp:=0
var next_wave:=24.0
var next_arm:=32.0
var next_weather:=48.0
var wave_index:=0
var shake:=0.0
var red_flash:=0.0
var enrage_until:=-1.0
var storm:=Vector2.ZERO
var storm_time:=0.0
var viewer:=0
var humans:=1
var riding:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var complaints:Array=[]
var serial:=0
var priority:Array=[]
var intro:=true

func _init(variant:=0, fixed_seed:=0,map_no:=0,race_no:=0):
	mode=variant
	map_index=0
	player_race=clampi(race_no,0,3)
	meadow=true
	seed_value=fixed_seed if fixed_seed!=0 else int(Time.get_unix_time_from_system()*1000)
	rng.seed=seed_value
	if meadow:
		field=Valley.new(seed_value)
		posts=field.posts
		for post in posts:lookup[post.id]=post
	for i in 4:bases.append(Valley.castle(i) if meadow else R.HOME[i])
	# Stable tie order, drawn once and written into the match record.
	for i in 4:priority.insert(rng.randi_range(0,i),i)
	full=([18500,111000,41000] if meadow else [16200,92000,41000])[mode]
	boss=full if mode!=2 else 3960
	opening_hp=boss
	phase=3 if mode==2 else 0
	if mode==2:
		next_wave=11
		next_arm=7
	elif mode==1:
		# Long matches reserve the first five minutes for economy, housing and
		# the first frontier. The central beast does not launch a wave or tentacle
		# during that protected opening window.
		next_wave=300.0
		next_arm=300.0
	for i in 4:_settle(i)
	if meadow:_spawn_guardians()
	if meadow:field.seal_pockets(teams[0].lord.p)
	for t in teams:
		rebuild_paths(t)
		for u in t.people:
			if u.kind=="worker":_find_job(t,u)

	if meadow:
		if mode==2:wave.finale()
		field.reveal(teams[viewer],false,0)

func spot(i:int,c:Vector2i,shape:=Vector2i.ONE)->Vector2:
	return bases[i]+Vector2(c*64)+Vector2(shape)*32

func cell(i:int,p:Vector2)->Vector2i:
	return Vector2i(((p-bases[i])/64.0).floor())

func absolute(i:int,c:Vector2i)->Vector2i:
	return c+Vector2i(bases[i]/64.0)

func ground(i:int,c:Vector2i)->bool:
	return field.land(absolute(i,c)) if meadow else R.ground(c)

func vision(p:Vector2)->bool:
	return not meadow or field.visible(p)

func _settle(i:int):
	var t={
		"id":i,"race":(player_race+i)%4,"base":bases[i],"res":[48,55,25,40],"soul":0,"tech":{"wealth":0,"navy":0,"arcana":0,"human_engineering":0,"human_military_discipline":0,"human_royalty":0,"legacy_arcana":0,"final_verdict":0},
		"mana":65.0,"level":1,"score":0,"people":[],"buildings":[],"occupied":{},"count":{},"objects":[],
		"wanderers":[],"threats":[],"cool":{},"income":0.0,
		"flag":spot(i,R.adapt(i,Vector2i(3,-1))),"flagged":false,"villagers":0,"army":0,"party":5,
		"route":AStarGrid2D.new(),"sources":[],"recruit":null,"lord":null,"trains":[],
		"arrows":float(3.4+i*0.54),"wave":0,"cast":null,"best":0,"kills":0,"jobs_done":0,
		"minion_time":8.0,"garrison":null,"surge":0,"heal":8.0,"bonus":0.0,"next_id":0,"repairs":0,"gems":0,"ai_timer":rng.randf_range(3,6),
		"hero_xp":0,"hero_level":1,"worker_timer":8.0,"worker_pause":"","research":null,"research_queue":[],
		"hero_cool":{"hero1":0.0,"hero2":0.0,"hero3":0.0},"hero_boost":0.0,"hero_shield":0.0,
		"worker_ring":0.0,"worker_ring_angle":0.0,"worker_ring_flash":0.0,
		"train_queue":[],"tree_queue":[],"underground_queue":[],"corpses":[],"mist_fields":[],
		"trade_license":false,"caravans":[],"market_stock":[0,0,0],"upkeep_remainder":0,"worker_auto":true,"labor_focus":"balanced","campaign":0,
		"age":1,"landmarks":{},"landmark_choice":{},"landmark_build":null,"items":[]
	}
	if mode==2:
		t.level=3
		if t.race==0:
			t.age=3
			t.tech.human_royalty=2
			t.tech.final_verdict=1
		# Endgame practice starts with the prerequisite research already complete.
		t.research_queue=[]
	teams.append(t)
	var nav:AStarGrid2D=t.route
	nav.region=Rect2i(-10,-6,20,12)
	nav.cell_size=Vector2(64,64)
	nav.offset=t.base+Vector2(32,32)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	if meadow:t.route=field.nav
	for data in [["hall",-3,-3],["house",-6,-3],["camp",1,-3],["wood",4,-6],["farm",-5,1],["guard",6,-4]]:
		var k:String=data[0]
		_make(t,k,R.adapt(i,Vector2i(data[1],data[2]),R.area(k)),true)
	if mode==2:
		for data in [["bolt",7,-3],["market",-7,0],["school",4,1],["beacon",5,-3]]:
			_make(t,data[0],R.adapt(i,Vector2i(data[1],data[2]),R.area(data[0])),true)
		t.mana=100.0
		t.tech.arcana=2
		t.tech.navy=1
		t.arrows=1.2+i*0.8
		t.ai_timer=0.8+1.2*i
	# Permanent harvest sites and island dressing. Land units use these same cell coordinates.
	for a in [[-7,-2],[-8,-2],[-8,-3],[-7,-4],[-6,-5],[-5,-5],[-4,-5],[-4,-6],[-3,-6],[0,-6],
			[-9,-1],[-10,0],[-9,1],[-8,1],[-9,2],[7,3],[6,3],[7,2],[8,1],[9,0],[8,0],[8,-1],
			[5,4],[4,4],[4,5],[2,5],[-4,5],[-5,5],[-6,4],[-7,4]]:
		var c=R.adapt(i,Vector2i(a[0],a[1]))
		if R.ground(c) and not t.occupied.has(c):
			var j=t.objects.size()
			var tree=_object(t,c,"tree",1+((j*17+int(j/3)+i)%4))
			if j==0:t.sources.append(tree)
	for a in [[-7,2],[-7,3],[-6,3]]:
		var c=R.adapt(i,Vector2i(a[0],a[1]))
		if not t.occupied.has(c):
			var mine=_object(t,c,"ore",t.sources.size()+1)
			if t.sources.size()==1:t.sources.append(mine)
	t.sources.append(first(t,"farm"))
	t.sources.append(first(t,"hall"))
	var l=unit(t,"lord",spot(i,R.adapt(i,Vector2i(0,0))))
	l.face=1 if R.SIDES[i]>0 else -1
	t.lord=l
	# Undead still use the human farmer placeholder for resource work. Their
	# construction jobs are handled by underground channels and never consume a
	# worker.
	var worker_count=6 if t.race in [0,2,3] else 0
	for j in worker_count:
		var c=R.adapt(i,[Vector2i(-5,-1),Vector2i(-5,0),Vector2i(-2,1),Vector2i(2,-1),Vector2i(-4,-1),Vector2i(-3,0)][j])
		var u=unit(t,"worker",spot(i,c))
		u.labor=j%4
		u.work=rng.randf_range(0,1)
	var opening_roster:Array
	if t.race==0:
		opening_roster=["human_spearman","human_gunner","human_shieldguard","human_gunner","human_spearman"]
	else:
		var legacy_prefix=["","elf","orc","undead"][t.race]
		opening_roster=["legacy_"+legacy_prefix+"_sword","legacy_"+legacy_prefix+"_bow","legacy_"+legacy_prefix+"_spear","legacy_"+legacy_prefix+"_bow","legacy_"+legacy_prefix+"_sword"]
	for j in (5 if meadow else 3):
		var p=spot(i,R.adapt(i,Vector2i(3+j%3,-1+int(j/3))))
		unit(t,opening_roster[j],p)
	if mode==2:
		unit(t,"human_witch" if t.race==0 else "legacy_"+["","elf","orc","undead"][t.race]+"_mage",t.flag+Vector2(0,50))
		unit(t,"human_gunner" if t.race==0 else "legacy_"+["","elf","orc","undead"][t.race]+"_bow",t.flag-Vector2(48,0))
	# No free wanderers are placed in the opening formation or spawned later.
	_assign_formation(t)

func _fill_fringe(t:Dictionary):
	# Small shore pockets behind the treeline are scenic rocks, not usable paths.
	var reachable={}
	var open=[Vector2i.ZERO]
	reachable[Vector2i.ZERO]=true
	while not open.is_empty():
		var u=open.pop_back()
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var c=u+d
			if not reachable.has(c) and walkable(t,c):
				reachable[c]=true
				open.append(c)
	for x in range(-10,10):
		for y in range(-6,6):
			var v=Vector2i(x,y)
			if walkable(t,v) and not reachable.has(v):_object(t,v,"grove",absi(x*7+y)%4+1)

func _object(t:Dictionary,c:Vector2i,k:String,style:int)->Dictionary:
	var obj={"kind":k,"tile":c,"p":spot(t.id,c),"style":style,"team":t.id}
	if meadow:field.set_solid(absolute(t.id,c),true)
	t.occupied[c]=obj
	t.objects.append(obj)
	return obj

func new_id()->int:
	serial+=1
	return serial

func content_id_for(t:Dictionary,k:String)->String:
	var requested:=str(k)
	if Content.get_unit_def(requested)!=null:return requested
	if requested in ["worker","lord"]:return ""
	var mechanic:=mechanic_key(requested)
	if t.race==0:
		var human_id={"spear":"human_spearman","sword":"human_shieldguard","bow":"human_gunner","raider":"human_knight","mage":"human_witch","monk":"human_priest"}.get(mechanic,"")
		if human_id!="":return human_id
	var race_name=["","elf","orc","undead"][clampi(int(t.race),1,3)]
	var legacy_id="legacy_"+race_name+"_"+mechanic
	return legacy_id if Content.get_unit_def(legacy_id)!=null else ""

## Returns the complete faction roster for a production building. Keeping this
## lookup in the simulation makes the barracks and academy cards use the same
## eight immutable unit definitions as the training queue.
func roster_for_building(t:Dictionary,building_kind:String)->Array:
	return production.roster_for_building(t,building_kind)

func unit_art_key(k:String)->String:
	return Visuals.unit_sheet(k)

func runtime_mechanic_key(content_id:String, fallback:String="")->String:
	if content_id.is_empty():return mechanic_key(fallback)
	var extended_runtime={
		"legacy_elf_tree":"spear","legacy_elf_deer":"monk",
		"legacy_orc_shaman":"monk","legacy_orc_rhino":"spear",
		"legacy_undead_necromancer":"mage","legacy_undead_dragon":"raider"}
	if extended_runtime.has(content_id):return str(extended_runtime[content_id])
	var parts=content_id.split("_")
	if content_id.begins_with("legacy_") and parts.size()>=3:return parts[2]
	return mechanic_key(content_id)

func _add_wanderer(t:Dictionary,p:Vector2):
	t.wanderers.append({"p":p,"kind":"wanderer","team":t.id,"id":new_id()})

func _spawn_guardians():
	return objective._spawn_guardians()

func guardian_struck(m:Dictionary,dmg:int,team:int):
	return objective.guardian_struck(m,dmg,team)

func _make(t:Dictionary,k:String,c:Vector2i,ready:=false)->Dictionary:
	return construction._make(t,k,c,ready)

func unit(t:Dictionary,k:String,p:Vector2)->Dictionary:
	var content_id:=content_id_for(t,str(k))
	var definition=Content.get_unit_def(content_id)
	var runtime_key:=runtime_mechanic_key(content_id,str(k))
	var base_stats:Array=R.SOLDIER.get(runtime_key,R.SOLDIER["sword"])
	var hp=100 if runtime_key in ["worker","lord"] else base_stats[0]
	var attack_tags=R.UNIT_ATTACK_TAGS.get(runtime_key,[]).duplicate()
	var defense_tags=R.UNIT_DEFENSE_TAGS.get(runtime_key,[]).duplicate()
	var damage_scale:=1.0
	var speed_scale:=1.0
	var range_value:=1.0
	if definition!=null:
		hp=int(definition.hp)
		attack_tags=definition.attack_tags.duplicate()
		defense_tags=definition.defense_tags.duplicate()
		# UnitDef values are already final values. Keep the legacy runtime
		# multipliers at one so the combat and HUD paths cannot apply them twice.
		damage_scale=1.0
		speed_scale=1.0
	var class_index=R.TROOPS.find(runtime_key)
	if definition==null and class_index>=0:
		# Unknown compatibility keys retain the old base values. All playable
		# combat units resolve through ContentRegistry before reaching here.
		hp=R.SOLDIER.get(runtime_key,R.SOLDIER["sword"])[0]
	var u={"kind":runtime_key,"content_id":content_id,"team":t.id,"id":new_id(),"p":p,"hp":hp,"max":hp,
		"path":PackedVector2Array(),"target":p,"dest":p,"walk":false,"face":1,"anim":"idle","anim_time":rng.randf(),
		"task":"idle","site":null,"labor":0,"work":0.0,"hold":0.0,"next":0.0,"personal":Vector2.ZERO,
		"dropoff":null,
		"riding":0,"moving":false,"ai":0.0,"away":false,"home":p,"cargo":-1,"locked":false,"safe":false,
		"cool":rng.randf_range(0.1,1.1),"hurt":0.0,"stuck":0.0,"repath":false,
		"race":t.race,"damage_scale":damage_scale,
		"speed_scale":speed_scale,
		"range_scale":1.0,
		"attack_tags":attack_tags,"defense_tags":defense_tags,
		"signature":str(definition.signature) if definition!=null else "",
		"supply":unit_supply_for(t,content_id) if definition!=null else 1}
	combat.init_unit(u)
	lookup[u.id]=u
	t.people.append(u)
	if k=="worker":t.villagers+=1
	elif k!="lord":t.army+=1
	return u

func revive_time(t:Dictionary)->float:
	return combat.revive_time(t)

func make_corpse(v:Dictionary,owner_team:int=-1):
	return combat.make_corpse(v,owner_team)

func _age_corpses(t:Dictionary,dt:float):
	return combat._age_corpses(t,dt)

func hero_xp(t:Dictionary,amount:int):
	return ability.hero_xp(t,amount)

func grant_relic_item(t:Dictionary):
	return objective.grant_relic_item(t)

func hero_cast(t:Dictionary,slot:int)->String:
	return ability.hero_cast(t,slot)

func civilian_cap(t:Dictionary)->int:
	return economy.civilian_cap(t)

func military_cap(t:Dictionary)->int:
	return economy.military_cap(t)

func cap(t:Dictionary)->int:
	return economy.cap(t)

func count(t:Dictionary,k:String)->int:
	return economy.count(t,k)

func first(t:Dictionary,k:String):
	return economy.first(t,k)

func has_room(t:Dictionary)->bool:
	return economy.has_room(t)

func stationed(t:Dictionary)->int:
	return economy.stationed(t)

func rebuild_paths(t:Dictionary):
	return movement.rebuild_paths(t)

func walkable(t:Dictionary,c:Vector2i)->bool:
	return movement.walkable(t,c)

func _wall_tiles(a:Vector2i,b:Vector2i)->Array:
	return construction._wall_tiles(a,b)

func _wall_accessible(t:Dictionary,tiles:Array)->bool:
	return construction._wall_accessible(t,tiles)

func _anchor_reached(p:Vector2,seen:Dictionary)->bool:
	return construction._anchor_reached(p,seen)

func check_wall(t:Dictionary,tiles:Array)->String:
	return construction.check_wall(t,tiles)

func near_tile(t:Dictionary,c:Vector2i,origin:=Vector2.INF)->Vector2i:
	return movement.near_tile(t,c,origin)

func _accessible(t:Dictionary,c:Vector2i,sz:Vector2i)->bool:
	return construction._accessible(t,c,sz)

func check_site(t:Dictionary,k:String,c:Vector2i,paths:=true)->String:
	return construction.check_site(t,k,c,paths)

func _resource_nodes(t:Dictionary,k:String)->Array:
	return economy.resource_nodes(t,k)

func _finished_buildings(t:Dictionary,k:String)->Array:
	return economy._finished_buildings(t,k)

func _nearest_dropoff(t:Dictionary,k:String,p:Vector2):
	return economy._nearest_dropoff(t,k,p)

func _nearby_mill_count(t:Dictionary,farm:Dictionary)->int:
	return economy._nearby_mill_count(t,farm)

func farm_food_per_minute(t:Dictionary,farm:Dictionary)->int:
	return economy.farm_food_per_minute(t,farm)

func _get_path(t:Dictionary,from:Vector2i,to:Vector2i)->PackedVector2Array:
	return movement._get_path(t,from,to)

func go(t:Dictionary,u:Dictionary,dest:Vector2):
	return movement.go(t,u,dest)

func _walk(u:Dictionary,dt:float,speed:float)->bool:
	return movement.walk(u,dt,speed)

func _pose(u:Dictionary,anim:String):
	return movement.pose(u,anim)

func emit(k:String,p:Vector2,life:=0.65,txt:="",team:=-1,end:=Vector2.ZERO):
	effects.append({"kind":k,"p":p,"age":0.0,"life":life,"text":txt,"team":team,"end":end})

func notice(txt:String,team:=-1):
	notices.push_front({"text":txt,"age":0.0,"team":team})
	if notices.size()>4:notices.pop_back()

func audio(k:String):
	if not sounds.has(k):sounds.append(k)

func _assign_formation(t:Dictionary):
	return movement.assign_formation(t)


func price(t:Dictionary,k:String)->Array:
	return economy.price(t,k)

func landmark_price(id:String)->Array:
	return economy.landmark_price(id)

func army_supply(t:Dictionary)->int:
	return economy.army_supply(t)

func unit_supply(k:String)->int:
	return economy.unit_supply(k)

func unit_supply_for(t:Dictionary,k:String)->int:
	return economy.unit_supply_for(t,k)

func has_room_for(t:Dictionary,k:String)->bool:
	return economy.has_room_for(t,k)

func credit_taxed_gold(t:Dictionary,amount:int)->int:
	return economy.credit_taxed_gold(t,amount)

func can(t:Dictionary,k:String)->String:
	return economy.can(t,k)

func spend(t:Dictionary,k:String):
	return economy.spend(t,k)

func build(t:Dictionary,k:String,c:Vector2i)->String:
	return construction.build(t,k,c)

func build_wall(t:Dictionary,tiles:Array)->String:
	return construction.build_wall(t,tiles)

func make_gate(t:Dictionary,b:Dictionary)->String:
	return construction.make_gate(t,b)

func toggle_gate(t:Dictionary,b:Dictionary):
	return construction.toggle_gate(t,b)

func toggle_gate_auto(t:Dictionary,b:Dictionary):
	return construction.toggle_gate_auto(t,b)

func _injured(t:Dictionary):
	return economy._injured(t)

func _closest(t:Dictionary,list:Array,point:Vector2=Vector2.INF):
	return economy.closest(t,list,point)

func command(t:Dictionary,k:String,target=null)->String:
	return session.order(t.id,k,int(target.x) if target!=null else 0,int(target.y) if target!=null else 0,target==null).text

func _resolve_action(t:Dictionary,k:String,target=null)->String:
	var requested:=str(k)
	var definition=Content.get_unit_def(requested)
	k=mechanic_key(requested)
	var err=can(t,requested)
	if err!="":return err
	var cost=price(t,requested)
	if k=="recruit":
		if target==null:target=_closest(t,t.wanderers)
		if target==null or not t.wanderers.has(target):return "没有可招募的流民"
		t.recruit=target
		go(t,t.lord,target.p)
	elif k=="rally":
		if target==null:target=t.lord.p
		if not ground(t.id,cell(t.id,target)):return "请在陆地插旗"
		t.flag=spot(t.id,near_tile(t,cell(t.id,target)))
		t.flagged=true
		_assign_formation(t)
		emit("ring",t.flag,0.75,"",t.id)
	elif k in R.SKILLS or k in ["human_engineering","human_military_discipline","human_royalty","final_verdict"]:
		return enqueue_research(t,k)
	elif k=="crown":
		t.level+=1
		var b=first(t,"hall")
		b.max+=200
		b.hp=b.max
		emit("ring",b.p,0.8,"",t.id)
	elif k=="trade":t.res[0]+=10
	elif k=="repair":
		var b=_injured(t)
		b.hp=mini(b.hp+115,b.max)
		emit("heal",b.p,0.8,"",t.id)
	elif k in ["thunder","meteor","verdict"]:_cast(t,k)
	elif Content.get_landmark_def(k)!=null:return start_landmark(t,k,target)
	elif k=="soulmist":
		t.soul-=30
		t.cool["soulmist"]=30.0
		t.mist_fields.append({"p":t.lord.p,"remain":16.0,"cool":0.0})
		emit("ring",t.lord.p,1.4,"",t.id)
		notice("魂雾术 · 召唤迷雾展开",t.id)
	else:return "尚未学会"
	# Charge the price quoted before the level changes.
	for j in cost.size():t.res[j]-=cost[j]
	if t.id==viewer:audio("coin" if k in R.TROOPS+["recruit","trade"] else "select")
	return ""

func mechanic_key(k:String)->String:
	return str(R.HUMAN_V2_ALIAS.get(k,k))

func unit_label(t:Dictionary,k:String)->String:
	var definition=Content.get_unit_def(str(k))
	if definition!=null:return str(definition.name)
	return R.race_unit_name(t.race,mechanic_key(k))

func unit_stats(u:Dictionary)->Array:
	return combat.unit_stats(u)

func enqueue_research(t:Dictionary,k:String)->String:
	return production.enqueue_research(t,k)

func _advance_research(t:Dictionary,dt:float):
	return production._advance_research(t,dt)

func _landmark_site(t:Dictionary,id:String)->Vector2i:
	return construction._landmark_site(t,id)

func build_landmark(t:Dictionary,id:String,c:Vector2i)->String:
	return construction.build_landmark(t,id,c)

func start_landmark(t:Dictionary,id:String,target=null)->String:
	return construction.start_landmark(t,id,target)

func _advance_landmark(t:Dictionary,dt:float):
	return construction._advance_landmark(t,dt)

func _construct(t:Dictionary,u:Dictionary,b:Dictionary):
	return construction.assign_builder(t,u,b)

func _pick_work(t:Dictionary,u:Dictionary)->int:
	return economy._pick_work(t,u)

func _find_job(t:Dictionary,u:Dictionary):
	return economy.find_job(t,u)

func _worker(t:Dictionary,u:Dictionary,dt:float):
	return economy._worker(t,u,dt)

func _train(t:Dictionary,dt:float):
	return production._train(t,dt)

func cancel_training(t:Dictionary,index:int)->String:
	return production.cancel_training(t,index)

func _lord(t:Dictionary,u:Dictionary,dt:float):
	return movement._lord(t,u,dt)

func direct(t:Dictionary,p:Vector2)->bool:
	return movement.direct(t,p)


func tower(t:Dictionary):
	return ability.tower(t)

func _flight(p:Vector2)->float:
	return ability.flight_time(p)

func power(t:Dictionary,k:String)->int:
	return ability.power(t,k)

func travel(t:Dictionary,k:String)->float:
	return ability.travel(t,k)

func _cast(t:Dictionary,k:String):
	return ability._cast(t,k)

func _interrupt(t:Dictionary):
	return ability.interrupt(t)

func missile(i:int,k:String,origin:Vector2,hit:Vector2,dmg:int,duration:float,enemy=null):
	return combat.missile(i,k,origin,hit,dmg,duration,enemy)

func _rank(a:Dictionary,b:Dictionary)->bool:
	return combat._rank(a,b)

func _projectiles(dt:float):
	return combat._projectiles(dt)

func _hurt_boss(s:Dictionary):
	return combat._hurt_boss(s)

func _struck(m:Dictionary,dmg:int,team:int):
	return combat.damage_monster(m,dmg,team)

func _dent(t:Dictionary,b:Dictionary,dmg:int):
	return combat.damage_building(t,b,dmg)

func _spawn(t:Dictionary,k:String,p:Vector2,warn:float,attacker:=-1):
	return wave._spawn(t,k,p,warn,attacker)

func _waves(dt:float):
	return wave._waves(dt)

func night()->bool:
	return wave.night()

func boss_shore(p:Vector2)->bool:
	return combat.boss_shore(p)


func _structures(t:Dictionary,dt:float):
	return combat._structures(t,dt)


func _ai_build(t:Dictionary,k:String)->bool:
	return ai._ai_build(t,k)

func _ai(t:Dictionary,dt:float):
	return ai._ai(t,dt)

func _kingdom(t:Dictionary,dt:float):
	_auto_workers(t,dt)
	_advance_landmark(t,dt)
	_age_corpses(t,dt)
	for mist in t.mist_fields.duplicate():
		mist.remain-=dt
		mist.cool=maxf(0.0,mist.get("cool",0.0)-dt)
		if mist.remain<=0:t.mist_fields.erase(mist)
	construction.update_gates(t)
	for k in t.cool.keys():t.cool[k]=0.0 if t.cool[k]<=dt+0.0001 else t.cool[k]-dt
	for k in t.hero_cool.keys():t.hero_cool[k]=0.0 if t.hero_cool[k]<=dt+0.0001 else t.hero_cool[k]-dt
	_advance_research(t,dt)
	t.hero_boost=maxf(0.0,t.hero_boost-dt)
	t.hero_shield=maxf(0.0,t.hero_shield-dt)
	var spell_level:float=t.tech.get("human_royalty",0) if t.race==0 else t.tech.get("arcana",0)
	t.mana=minf(100.0,t.mana+dt*(0.55+count(t,"school")*0.42+spell_level*0.28))
	t.minion_time-=dt
	# Free wanderers were removed from the opening and are no longer spawned.
	if turn%240==0:
		credit_taxed_gold(t,t.level+1)
	_structures(t,dt)
	_special_buildings(t,dt)
	_train(t,dt)
	combat.maintain(t,dt)
	for u in t.people.duplicate():
		if u.away:continue
		u.anim_time+=dt
		u.hold-=dt
		u.next-=dt
		u.cool-=dt
		u.hurt-=dt
		if u.kind=="lord":_lord(t,u,dt)
		elif u.kind=="worker":_worker(t,u,dt)
		else:movement.move(t,u,dt)
	if not is_player(t.id):
		_ai(t,dt)
		if meadow:ai.plan(t,dt)

func _auto_workers(t:Dictionary,dt:float):
	return economy._auto_workers(t,dt)

func _special_buildings(t:Dictionary,dt:float):
	return construction._special_buildings(t,dt)

func step():
	if winner>=0:return
	turn+=1
	elapsed=turn*R.STEP
	shake=maxf(0,shake-R.STEP)
	red_flash=maxf(0,red_flash-R.STEP)
	for o in effects.duplicate():
		o.age+=R.STEP
		if o.age>=o.life:effects.erase(o)
	for n in notices.duplicate():
		n.age+=R.STEP
		if n.age>=4.0:notices.erase(n)
	if turn==[4560,23000,1120][mode]:notice("潮势加剧 · 四岛守军齐射逐渐增强")
	objective.objectives(R.STEP)
	wave.riptide()
	if turn%2==0:movement.space_out()
	if turn%6==1:field.reveal(teams[viewer],night(),turn)
	_waves(R.STEP)
	if turn%4==1:combat.refresh_buckets()
	for t in teams:_kingdom(t,R.STEP)
	_projectiles(R.STEP)

# Commands contain only an action name and two integers. Local and LAN games
# use this same validation and resolution path.
func is_player(i:int)->bool:
	return (humans & (1<<i))!=0

func apply_order(slot:int,k:String,x:int=0,y:int=0)->String:
	return session.order(slot,k,x,y).text

func apply_command(order) -> Result:
	var t=teams[order.player_slot]
	var k=String(order.command_id)
	var p=order.payload
	var x=int(p.get("x",0))
	var y=int(p.get("y",0))
	var reason=""
	var code: StringName=&"unavailable"
	match p.category:
		"training":
			var quote=p.get("quote_key",k)
			code=production.check_training(t,quote)
			if code!=&"ok":
				return Result.new(code,production.training_message(t,quote,code))
			production.enqueue(t,k,quote)
		"building":
			reason=build(t,k,Vector2i(x,y))
			code=&"cannot_build"
		"landmark":
			reason=_resolve_action(t,k,null if p.get("auto_site",false) else Vector2i(x,y))
			code=&"landmark_unavailable"
		"wall":
			var cells=p.ids
			reason=build_wall(t,_wall_tiles(Vector2i(cells[0],cells[1]),Vector2i(cells[2],cells[3])))
			code=&"invalid_wall"
		"squad":
			reason=movement.receive(t,k,p.ids,x,y)
			code=&"invalid_target"
		_:
			reason=_execute_action(t,k,x,y)
			if k=="cancel_train":code=&"invalid_queue_index"
			if k=="recruit":code=&"retired_command"
	return Result.new() if reason=="" else Result.new(code,reason)

func _execute_action(t:Dictionary,k:String,x:int,y:int)->String:
	match k:
		"move":riding[t.id]=Vector2(clampi(x,-1,1),clampi(y,-1,1))
		"go":
			if not direct(t,Vector2(x,y)):return "领主可在自己的岛上骑行"
		"party":t.party=clampi(t.party+clampi(x,-1,1),1,5)
		"rally":return _resolve_action(t,k,Vector2(x,y))
		"cancel_train":return cancel_training(t,x)
		"hero1","hero2","hero3":return hero_cast(t,int(k.right(1)))
		"gate","gate_toggle","gate_auto":
			var wall=lookup.get(x)
			if wall==null or wall.team!=t.id or wall.kind!="wall":return "先选中己方城墙"
			if k=="gate":return make_gate(t,wall)
			if not wall.gate:return "先选中己方城门"
			if k=="gate_toggle":toggle_gate(t,wall)
			else:toggle_gate_auto(t,wall)
		"worker_auto_toggle","focus_next":
			if t.race not in [0,2]:return "当前种族不适用"
			if k=="worker_auto_toggle":
				t.worker_auto=not t.worker_auto
				notice("自动劳动力"+("已开启" if t.worker_auto else "已关闭"),t.id)
			else:
				var focuses=["balanced","gold","wood","ore","food"]
				t.labor_focus=focuses[(focuses.find(t.labor_focus)+1)%focuses.size()]
				notice("劳动力焦点 · "+t.labor_focus,t.id)
		_:return _resolve_action(t,k)
	return ""

func network_step(mask:int,orders:Array):
	var protocol=preload("res://game/infrastructure/net/protocol.gd")
	return session.network_step(mask,protocol.decode(orders,session))

func update_humans(mask:int):
	if humans!=mask:
		for i in 4:
			if is_player(i) and not mask&(1<<i):
				riding[i]=Vector2.ZERO
				notice(R.LORDS[i]+"离开，电脑接管",i)
		humans=mask

func fingerprint()->int:
	var values=[turn,boss,phase,winner,rng.state,monsters.size(),shots.size(),serial]
	for s in posts:values.append_array([s.team,int(s.progress*100),s.contender,s.get("guards_left",0),int(s.get("cleanup",0.0)*10)])
	for t in teams:
		for u in t.people:
			if u.kind!="worker":values.append_array([u.id,u.cmd,u.hp,u.p.round()])
		values.append_array([t.score,t.race,t.hero_xp,t.hero_level,t.army,t.villagers,t.res,t.level,t.age,t.landmark_choice,t.landmarks,t.items,t.buildings.size(),t.lord.p.round(),t.party,t.train_queue.size(),t.tree_queue.size(),t.underground_queue.size(),t.corpses.size(),t.mist_fields.size(),t.upkeep_remainder,t.worker_auto,t.labor_focus,t.research,t.research_queue,t.tech,t.cast.get("kind","") if t.cast!=null else ""])
	return hash(values)
