@tool
class_name SetupSystem
extends "res://game/domain/systems/match_system.gd"
const Valley=preload("res://game/domain/world/terrain_map.gd")
func initialize(variant:=0, fixed_seed:=0,map_no:=0,race_no:=0):
	var state=_owner.get_ref()
	state.mode=variant
	state.map_index=0
	state.player_race=clampi(race_no,0,3)
	state.meadow=true
	state.seed_value=fixed_seed if fixed_seed!=0 else int(Time.get_unix_time_from_system()*1000)
	state.rng.seed=state.seed_value
	if state.meadow:
		state.field=Valley.new(state.seed_value)
		state.posts=state.field.posts
		for post in state.posts:state.lookup[post.id]=post
	for i in 4:state.bases.append(Valley.castle(i) if state.meadow else R.HOME[i])
	# Stable tie order, drawn once and written into the match record.
	for i in 4:state.priority.insert(state.rng.randi_range(0,i),i)
	state.full=([18500,111000,41000] if state.meadow else [16200,92000,41000])[state.mode]
	state.boss=state.full if state.mode!=2 else 3960
	state.opening_hp=state.boss
	state.phase=3 if state.mode==2 else 0
	if state.mode==2:
		state.next_wave=11
		state.next_arm=7
	elif state.mode==1:
		# Long matches reserve the first five minutes for economy, housing and
		# the first frontier. The central beast does not launch a wave or tentacle
		# during that protected opening window.
		state.next_wave=300.0
		state.next_arm=300.0
	for i in 4:settle(i)
	if state.meadow:state.objective.spawn_guardians()
	if state.meadow:state.field.seal_pockets(state.teams[0].lord.p)
	for t in state.teams:
		state.movement.rebuild_paths(t)
		for u in t.people:
			if u.kind=="worker":state.economy.find_job(t,u)

	if state.meadow:
		if state.mode==2:state.wave.finale()
		state.field.fog.reveal(state.teams[state.viewer],false,0)

func settle(i:int):
	var state=_owner.get_ref()
	var t:=Model.Team.new()
	t.id=i
	t.race=(state.player_race+i)%4
	t.base=state.bases[i]
	t.res=[48,55,25,40]
	t.soul=0
	t.tech={"wealth":0,"navy":0,"arcana":0,"human_engineering":0,"human_military_discipline":0,"human_royalty":0,"legacy_arcana":0,"final_verdict":0}
	t.mana=65.0
	t.level=1
	t.score=0
	t.people=[]
	t.buildings=[]
	t.occupied={}
	t.count={}
	t.objects=[]
	t.wanderers=[]
	t.threats=[]
	t.cool={}
	t.income=0.0
	t.flag=state.spot(i,R.adapt(i,Vector2i(3,-1)))
	t.flagged=false
	t.villagers=0
	t.army=0
	t.party=5
	t.route=AStarGrid2D.new()
	t.sources=[]
	t.recruit=null
	t.lord=null
	t.trains=[]
	t.arrows=float(3.4+i*0.54)
	t.wave=0
	t.cast=null
	t.best=0
	t.kills=0
	t.jobs_done=0
	t.minion_time=8.0
	t.garrison=null
	t.surge=0
	t.heal=8.0
	t.bonus=0.0
	t.next_id=0
	t.repairs=0
	t.gems=0
	t.ai_timer=state.rng.randf_range(3,6)
	t.hero_xp=0
	t.hero_level=1
	t.worker_timer=8.0
	t.worker_pause=""
	t.research=null
	t.research_queue=[]
	t.hero_cool={"hero1":0.0,"hero2":0.0,"hero3":0.0}
	t.hero_boost=0.0
	t.hero_shield=0.0
	t.worker_ring=0.0
	t.worker_ring_angle=0.0
	t.worker_ring_flash=0.0
	t.train_queue=[]
	t.tree_queue=[]
	t.underground_queue=[]
	t.corpses=[]
	t.mist_fields=[]
	t.trade_license=false
	t.caravans=[]
	t.market_stock=[0,0,0]
	t.upkeep_remainder=0
	t.worker_auto=true
	t.labor_focus="balanced"
	t.campaign=0
	t.age=1
	t.landmarks={}
	t.landmark_choice={}
	t.landmark_build=null
	t.items=[]
	if state.mode==2:
		t.level=3
		if t.race==0:
			t.age=3
			t.tech.human_royalty=2
			t.tech.final_verdict=1
		# Endgame practice starts with the prerequisite research already complete.
		t.research_queue=[]
	state.teams.append(t)
	var nav:AStarGrid2D=t.route
	nav.region=Rect2i(-10,-6,20,12)
	nav.cell_size=Vector2(64,64)
	nav.offset=t.base+Vector2(32,32)
	nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	nav.update()
	if state.meadow:t.route=state.field.paths.grid
	for data in [["hall",-3,-3],["house",-6,-3],["camp",1,-3],["wood",4,-6],["farm",-5,1],["guard",6,-4]]:
		var k:String=data[0]
		state.construction.make(t,k,R.adapt(i,Vector2i(data[1],data[2]),R.area(k)),true)
	if state.mode==2:
		for data in [["bolt",7,-3],["market",-7,0],["school",4,1],["beacon",5,-3]]:
			state.construction.make(t,data[0],R.adapt(i,Vector2i(data[1],data[2]),R.area(data[0])),true)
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
			var tree=object(t,c,"tree",1+((j*17+int(j/3)+i)%4))
			if j==0:t.sources.append(tree)
	for a in [[-7,2],[-7,3],[-6,3]]:
		var c=R.adapt(i,Vector2i(a[0],a[1]))
		if not t.occupied.has(c):
			var mine=object(t,c,"ore",t.sources.size()+1)
			if t.sources.size()==1:t.sources.append(mine)
	t.sources.append(state.economy.first(t,"farm"))
	t.sources.append(state.economy.first(t,"hall"))
	var l=state.spawn.unit(t,"lord",state.spot(i,R.adapt(i,Vector2i(0,0))))
	l.face=1 if R.SIDES[i]>0 else -1
	t.lord=l
	# Undead still use the human farmer placeholder for resource work. Their
	# construction jobs are handled by underground channels and never consume a
	# worker.
	var worker_count=6 if t.race in [0,2,3] else 0
	for j in worker_count:
		var c=R.adapt(i,[Vector2i(-5,-1),Vector2i(-5,0),Vector2i(-2,1),Vector2i(2,-1),Vector2i(-4,-1),Vector2i(-3,0)][j])
		var u=state.spawn.unit(t,"worker",state.spot(i,c))
		u.labor=j%4
		u.work=state.rng.randf_range(0,1)
	var opening_roster:Array
	if t.race==0:
		opening_roster=["human_spearman","human_gunner","human_shieldguard","human_gunner","human_spearman"]
	else:
		var legacy_prefix=["","elf","orc","undead"][t.race]
		opening_roster=["legacy_"+legacy_prefix+"_sword","legacy_"+legacy_prefix+"_bow","legacy_"+legacy_prefix+"_spear","legacy_"+legacy_prefix+"_bow","legacy_"+legacy_prefix+"_sword"]
	for j in (5 if state.meadow else 3):
		var p=state.spot(i,R.adapt(i,Vector2i(3+j%3,-1+int(j/3))))
		state.spawn.unit(t,opening_roster[j],p)
	if state.mode==2:
		state.spawn.unit(t,"human_witch" if t.race==0 else "legacy_"+["","elf","orc","undead"][t.race]+"_mage",t.flag+Vector2(0,50))
		state.spawn.unit(t,"human_gunner" if t.race==0 else "legacy_"+["","elf","orc","undead"][t.race]+"_bow",t.flag-Vector2(48,0))
	# No free wanderers are placed in the opening formation or spawned later.
	state.movement.assign_formation(t)

func fill_fringe(t:Model.Team):
	var state=_owner.get_ref()
	# Small shore pockets behind the treeline are scenic rocks, not usable paths.
	var reachable={}
	var open=[Vector2i.ZERO]
	reachable[Vector2i.ZERO]=true
	while not open.is_empty():
		var u=open.pop_back()
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var c=u+d
			if not reachable.has(c) and state.movement.walkable(t,c):
				reachable[c]=true
				open.append(c)
	for x in range(-10,10):
		for y in range(-6,6):
			var v=Vector2i(x,y)
			if state.movement.walkable(t,v) and not reachable.has(v):object(t,v,"grove",absi(x*7+y)%4+1)

func object(t:Model.Team,c:Vector2i,k:String,style:int)->Model.Site:
	var state=_owner.get_ref()
	var obj:=Model.Site.new()
	obj.kind=k
	obj.tile=c
	obj.p=state.spot(t.id,c)
	obj.style=style
	obj.team=t.id
	if state.meadow:state.field.paths.set_solid(state.absolute(t.id,c),true)
	t.occupied[c]=obj
	t.objects.append(obj)
	return obj

func add_wanderer(t:Model.Team,p:Vector2):
	var state=_owner.get_ref()
	var wanderer:=Model.Site.new()
	wanderer.p=p
	wanderer.kind="wanderer"
	wanderer.team=t.id
	wanderer.id=state.new_id()
	t.wanderers.append(wanderer)
