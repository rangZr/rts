@tool
extends RefCounted
## Pure simulation. No scene-tree time or renderer callbacks decide damage.
const R = preload("res://game/rules.gd")
const CENTER = Vector2(0,-34)
const Valley=preload("res://game/valley.gd")
const Tactics=preload("res://game/tactics.gd")
const Content=preload("res://game/content_registry.gd")
var mode:=0
var meadow:=true
var field
var troops=Tactics.new()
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
		if mode==2:troops.finale(self)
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

func _new_id()->int:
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
	var out:Array=[]
	var race_index:=clampi(int(t.get("race",0)),0,Content.RACES.size()-1)
	for unit_id in Content.RACES[race_index].roster:
		var definition=Content.get_unit_def(str(unit_id))
		if definition!=null and str(definition.get("required_building","camp"))==building_kind:
			out.append(str(unit_id))
	return out

## Returns the normalized art sheet for a content unit.  The three legacy
## races use the supplied four-direction sheets converted to the same 192 px
## animation-strip format as the rest of the game. A human spearman sheet is
## the explicit fallback when a future legacy unit has no supplied artwork.
func unit_art_key(k:String)->String:
	var requested:=str(k)
	var definition=Content.get_unit_def(requested)
	if definition==null:
		var mechanic=mechanic_key(requested)
		var race_name=["human","elf","orc","undead"][clampi(int(viewer),0,3)]
		if race_name!="human":requested="legacy_"+race_name+"_"+mechanic
	# Human definitions use their own faction sheets. This keeps each human
	# card distinct while retaining a deterministic silhouette for the roster.
	if definition!=null and int(definition.get("race",-1))==0:
		var human_model:=str(definition.get("visual_key","lancer"))
		var human_key:="0/"+human_model+"_run"
		if ResourceLoader.exists("res://art/"+human_key+".png"):return human_key
	if requested.begins_with("legacy_"):
		# The design's plague ballista has no matching supplied four-direction
		# sheet. Keep this slot visibly honest by using the human spearman
		# fallback instead of borrowing an unrelated faction silhouette.
		if requested=="legacy_undead_raider":return "0/lancer_run"
		var parts=requested.split("_")
		if parts.size()>=3:
			var generated="generated_units/"+str(parts[1])+"_"+str(parts[2])
			if ResourceLoader.exists("res://art/"+generated+".png"):return generated
	# Missing art uses the human spearman as the explicit replacement requested
	# by the art specification.
	return "0/lancer_run"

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
	t.wanderers.append({"p":p,"kind":"wanderer","team":t.id,"id":_new_id()})

func _spawn_guardians():
	# Neutral camps use real combat entities. They stay bound to the point,
	# patrol inside its radius and become normal targets for player attacks.
	for s in posts:
		var total:int=s.get("guards_left",0)
		if total<=0:continue
		var hp_each:int=64+int(s.get("guard_level",1))*14
		s.guard_hp=total*hp_each
		for i in total:
			var angle=TAU*float(i)/maxi(1,total)
			var p=s.p+Vector2.from_angle(angle)*(42.0+12.0*(i%2))
			var m={"kind":"guardian","guardian":true,"guardian_type":i%3,"post_id":s.id,
				"id":_new_id(),"p":p,"spawn":p,"home":s.p,"max":hp_each,"hp":hp_each,
				"team":-1,"target":-1,"warn":0.0,"duration":0.0,"hit":0.0,
				"flash":0.0,"age":0.0,"strike":0.0,"victim":null}
			monsters.append(m)
			lookup[m.id]=m

func guardian_struck(m:Dictionary,dmg:int,team:int):
	if m==null or m.hp<=0:return
	m.hp-=dmg
	m.flash=0.12
	emit("hit",m.p-Vector2(0,24),0.27,"",team)
	if m.hp>0:return
	var post=lookup.get(m.post_id)
	make_corpse(m,team)
	monsters.erase(m)
	lookup.erase(m.id)
	if post!=null:
		post.guards_left=maxi(0,int(post.get("guards_left",0))-1)
		post.guard_hp=maxi(0,int(post.get("guard_hp",0))-m.max)
		if post.guards_left==0 and post.team<0:
			post.cleanup=5.0
			post.contender=-1
			post.progress=0.0
			notice("守护者已击败 · 清理营地 5 秒",viewer)
	if team>=0:
		teams[team].res[0]+=2
		hero_xp(teams[team],4)
		if teams[team].race==3:teams[team].soul+=1
	emit("splash",m.p,0.65)

func _make(t:Dictionary,k:String,c:Vector2i,ready:=false)->Dictionary:
	var sz=R.area(k)
	var hp=R.base_hp(k)
	var b={
		"kind":k,"team":t.id,"id":_new_id(),"tile":c,"p":spot(t.id,c,sz),
		"hp":hp if ready else int(hp*0.25),"max":hp,"build":1.0 if ready else 0.0,
		"charge":rng.randf_range(1.4,4.2),"repair":0.0,"field":rng.randf(),"since":elapsed,"builder":0,
		"cool":0.0,"ruin":0.0,"last_hit":-10.0,"gate":false,"open":false,"auto_gate":false,"passage_until":0.0
	}
	b.rally=null
	lookup[b.id]=b
	t.buildings.append(b)
	for x in sz.x:
		for y in sz.y:
			var q=c+Vector2i(x,y)
			t.occupied[q]=b
			if meadow:
				var here=absolute(t.id,q)
				# A wall is a construction site until a worker finishes it.
				# Other buildings keep their original footprint reservation while
				# under construction so workers can build safely around them.
				field.set_solid(here,ready or k!="wall")
				occupied_all[here]=b
	if ready:t.count[k]=t.count.get(k,0)+1
	return b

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
	var u={"kind":runtime_key,"content_id":content_id,"team":t.id,"id":_new_id(),"p":p,"hp":hp,"max":hp,
		"path":PackedVector2Array(),"target":p,"dest":p,"walk":false,"face":1,"anim":"idle","anim_time":rng.randf(),
		"task":"idle","site":null,"labor":0,"work":0.0,"hold":0.0,"next":0.0,"personal":Vector2.ZERO,
		"dropoff":null,
		"riding":0,"moving":false,"ai":0.0,"away":false,"home":p,"cargo":-1,"locked":false,"safe":false,
		"cool":rng.randf_range(0.1,1.1),"hurt":0.0,"stuck":0.0,"repath":false,
		"race":t.race,"damage_scale":damage_scale,
		"speed_scale":speed_scale,
		"range_scale":1.0,
		"attack_tags":attack_tags,"defense_tags":defense_tags,
		"signature":str(definition.get("signature","")) if definition!=null else "",
		"supply":unit_supply_for(t,content_id) if definition!=null else 1}
	troops.init_unit(u)
	lookup[u.id]=u
	t.people.append(u)
	if k=="worker":t.villagers+=1
	elif k!="lord":t.army+=1
	return u

func revive_time(t:Dictionary)->float:
	return 20.0+8.0*maxi(0,t.hero_level-1)

func make_corpse(v:Dictionary,owner_team:int=-1):
	# Corpses are passive timed records. They cannot be selected, moved or
	# destroyed by another player, and their value expires naturally.
	var victim_team=int(v.get("team",-1))
	var owner=owner_team if owner_team>=0 and owner_team<teams.size() else victim_team
	if owner<0 or owner>=teams.size():owner=viewer
	if owner<0 or owner>=teams.size():return
	var death={}
	if v.has("race"):
		var kind=str(v.get("kind","warrior"))
		death={"race":int(v.get("race",-1)),"team":victim_team,
			"source":("pawn" if kind=="worker" else R.PERSON.get(kind,"warrior")),
			"face":int(v.get("face",1))}
	teams[owner].corpses.append({"id":_new_id(),"p":v.p,"kind":v.get("kind","unit"),"age":0.0,"life":24.0,"death":death})

func _age_corpses(t:Dictionary,dt:float):
	for corpse in t.corpses.duplicate():
		corpse.age+=dt
		if corpse.age>=corpse.life:t.corpses.erase(corpse)

func hero_xp(t:Dictionary,amount:int):
	if amount<=0:return
	t.hero_xp+=amount
	while t.hero_level<5 and t.hero_xp>=t.hero_level*100:
		t.hero_xp-=t.hero_level*100
		t.hero_level+=1
		t.lord.max=roundi(t.lord.max*1.08)
		t.lord.hp=t.lord.max
		if t.id==viewer:notice("领主升至 %d 级"%t.hero_level,t.id)

func grant_relic_item(t:Dictionary):
	if t.items.size()>=3:return
	var order=["iron_seal","royal_banner","tide_lens"]
	for item_id in order:
		if item_id in t.items:continue
		t.items.append(item_id)
		if item_id=="iron_seal":
			for b in t.buildings:
				b.max=roundi(float(b.max)*1.10)
				b.hp=b.max
		if t.id==viewer:notice("获得装备 · "+str(Content.get_item_def(item_id).name),t.id)
		return

func hero_cast(t:Dictionary,slot:int)->String:
	if slot<1 or slot>3:return "无效领主技能"
	if t.lord.away:return "领主正在休养"
	var key="hero"+str(slot)
	var costs=[0,20,30,50]
	var cooldowns=[0.0,18.0,24.0,45.0]
	if t.hero_cool.get(key,0.0)>0.0:return "技能冷却还剩 %.1f 秒"%t.hero_cool[key]
	if slot==3 and t.hero_level<5:return "终极技能需要领主 5 级"
	if t.mana<costs[slot]:return "法力不足"
	t.mana-=costs[slot]
	t.hero_cool[key]=cooldowns[slot]
	match slot:
		1:
			t.hero_boost=8.0
			notice("鼓舞 · 部队伤害提升",t.id)
		2:
			t.hero_shield=5.0
			notice("圣盾 · 领主附近部队获得保护",t.id)
		3:
			t.hero_boost=15.0
			for u in t.people:
				if u.kind in R.TROOPS and troops.can_select(u):u.cool=0.0
			notice("王者命令 · 部队立即整备",t.id)
	emit("ring",t.lord.p,1.0,"",t.id)
	return ""

func civilian_cap(t:Dictionary)->int:
	return 9+count(t,"house")*5+(t.level-1)*3

func military_cap(t:Dictionary)->int:
	return 9+count(t,"house")*5+(t.level-1)*3

func cap(t:Dictionary)->int:
	# Compatibility alias for older callers that used the single population cap.
	return civilian_cap(t)

func count(t:Dictionary,k:String)->int:
	return t.count.get(k,0)

func first(t:Dictionary,k:String):
	for b in t.buildings:
		if b.kind==k and b.build>=1.0 and b.hp>0:return b
	return null

func has_room(t:Dictionary)->bool:
	return t.villagers<civilian_cap(t)

func stationed(t:Dictionary)->int:
	var n=0
	for u in t.people:
		if u.kind in R.TROOPS and not u.away and u.hp>0:n+=1
	return n

func rebuild_paths(t:Dictionary):
	var g:AStarGrid2D=t.route
	if not meadow:
		for x in range(-10,10):
			for y in range(-6,6):
				var c=Vector2i(x,y)
				g.set_point_solid(c,not R.ground(c) or t.occupied.has(c))
	for u in t.people:
		if u.away:continue
		var from=cell(t.id,u.p)
		if not walkable(t,from):
			u.p=spot(t.id,near_tile(t,from))
		if u.path.size()>0:
			go(t,u,u.target)
	if not walkable(t,cell(t.id,t.flag)):
		t.flag=spot(t.id,near_tile(t,cell(t.id,t.flag)))
	for f in t.wanderers:
		if not walkable(t,cell(t.id,f.p)):
			f.p=spot(t.id,near_tile(t,cell(t.id,f.p)))
			if t.recruit!=null and t.recruit.id==f.id:go(t,t.lord,f.p)
	for b in t.buildings:
		if b.kind=="wall" and b.get("gate",false):
			field.set_solid(absolute(t.id,b.tile),not b.get("open",false))

func walkable(t:Dictionary,c:Vector2i)->bool:
	if not meadow:return R.ground(c) and not t.occupied.has(c)
	var q=absolute(t.id,c)
	if not field.open_tile(q):return false
	var occupied=occupied_all.get(q)
	if occupied==null:return true
	if occupied.kind=="wall":
		# Unfinished walls are scaffolds and remain passable. A completed
		# wall blocks everyone, while its own open gate remains usable.
		if occupied.build<1.0:return true
		return occupied.get("gate",false) and occupied.team==t.id
	return true

func _wall_tiles(a:Vector2i,b:Vector2i)->Array:
	if absi(b.x-a.x)>=absi(b.y-a.y):b=Vector2i(b.x,a.y)
	else:b=Vector2i(a.x,b.y)
	var out=[]
	var step=Vector2i(signi(b.x-a.x),signi(b.y-a.y))
	var p=a
	out.append(p)
	while p!=b:
		p+=step
		out.append(p)
	return out

func _wall_accessible(t:Dictionary,tiles:Array)->bool:
	if not meadow:return true
	var changed=[]
	for c in tiles:
		var q=absolute(t.id,c)
		if field.open_tile(q):
			field.set_solid(q,true)
			changed.append(q)
	var start=absolute(t.id,cell(t.id,t.people[0].p if not t.people.is_empty() else t.base))
	if not field.open_tile(start):
		for d in Valley.DIRS:
			if field.open_tile(start+d):
				start+=d
				break
	var queue=[start]
	var seen={start:true}
	var idx=0
	while idx<queue.size():
		var cur=queue[idx]
		idx+=1
		for d in Valley.DIRS:
			var nxt=cur+d
			if field.open_tile(nxt) and not seen.has(nxt):
				seen[nxt]=true
				queue.append(nxt)
	for u in t.people:
		if u.kind=="worker" and not _anchor_reached(u.p,seen):
			for q in changed:field.set_solid(q,false)
			return false
	for source in t.sources.slice(0,2):
		if source!=null and source.has("p") and not _anchor_reached(source.p,seen):
			for q in changed:field.set_solid(q,false)
			return false
	for q in changed:field.set_solid(q,false)
	return true

func _anchor_reached(p:Vector2,seen:Dictionary)->bool:
	var c=Valley.tile(p)
	if seen.has(c):return true
	for d in Valley.DIRS:
		if seen.has(c+d):return true
	return false

func check_wall(t:Dictionary,tiles:Array)->String:
	if not meadow:return "草地地图才能拖出城墙"
	if tiles.is_empty():return "请选择城墙位置"
	if tiles.size()>32:return "单次最多拖出 32 格城墙"
	var unique={}
	for c in tiles:
		if unique.has(c):return "城墙不能重复占格"
		unique[c]=true
		if not ground(t.id,c):return "城墙必须建在陆地上"
		if t.occupied.has(c):return "城墙位置已有建筑或资源"
		var at=spot(t.id,c)
		var allowed=at.distance_squared_to(t.base)<pow(690+76*t.level,2)
		for b in t.buildings:
			if b.build>=1 and b.kind in ["wall","guard","beacon","outpost"] and at.distance_squared_to(b.p)<pow(320,2):allowed=true
		for s in posts:
			if s.team==t.id and at.distance_to(s.p)<536:allowed=true
		if not allowed:return "超出领地 · 请先占领附近据点"
	if not _wall_accessible(t,tiles):return "不能封死主城出口或居民工作区"
	var cost=R.COST["wall"]
	for j in cost.size():
		if t.res[j]<cost[j]*tiles.size():return "%s还缺 %d"%[R.RESOURCE[j],cost[j]*tiles.size()-t.res[j]]
	return ""

func near_tile(t:Dictionary,c:Vector2i,origin:=Vector2.INF)->Vector2i:
	if walkable(t,c):return c
	var best=Vector2i.ZERO
	var low=INF
	for r in range(1,18):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if abs(x)!=r and abs(y)!=r:continue
				var q=c+Vector2i(x,y)
				if not walkable(t,q):continue
				var score=spot(t.id,q).distance_squared_to(origin) if origin!=Vector2.INF else float(x*x+y*y)
				if score<low:
					best=q
					low=score
		if low<INF:return best
	return best

func _accessible(t:Dictionary,c:Vector2i,sz:Vector2i)->bool:
	# Flood-fill before placing. Never trap a worker or seal off an industry.
	var free={}
	for x in range(-10,10):
		for y in range(-6,6):
			var v=Vector2i(x,y)
			if walkable(t,v) and not Rect2i(c,sz).has_point(v): free[v]=true
	if free.size()<20:return false
	var open=[free.keys()[0]]
	free.erase(open[0])
	while not open.is_empty():
		var v=open.pop_back()
		for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			if free.erase(v+d):open.append(v+d)
	if not free.is_empty():return false
	for obj in t.buildings+t.sources.slice(0,2):
		var footprint=R.area(obj.kind)
		var door=false
		var rect=Rect2i(c,sz)
		for x in range(-1,footprint.x+1):
			for y in range(-1,footprint.y+1):
				var p=obj.tile+Vector2i(x,y)
				if walkable(t,p) and not rect.has_point(p):
					door=true
					break
			if door:break
		if not door:return false
	return true

func check_site(t:Dictionary,k:String,c:Vector2i,paths:=true)->String:
	var sz=R.area(k)
	var centre=spot(t.id,c,sz)
	if k=="wood" and _resource_nodes(t,"tree").all(func(node):return node.p.distance_to(centre)>300.0):return "伐木场必须建在树林附近"
	if k=="mine" and _resource_nodes(t,"ore").all(func(node):return node.p.distance_to(centre)>300.0):return "矿场必须建在矿石附近"
	return troops.site(self,t,k,c,paths)

func _resource_nodes(t:Dictionary,k:String)->Array:
	var nodes=[]
	for obj in t.objects:
		if obj.get("kind","")==k:nodes.append(obj)
	return nodes

func _finished_buildings(t:Dictionary,k:String)->Array:
	var buildings=[]
	for b in t.buildings:
		if b.kind==k and b.build>=1.0 and b.hp>0:buildings.append(b)
	return buildings

func _nearest_dropoff(t:Dictionary,k:String,p:Vector2):
	var options=_finished_buildings(t,k)
	if options.is_empty() and k!="hall":options=_finished_buildings(t,"hall")
	return _closest(t,options,p) if not options.is_empty() else null

func _nearby_mill_count(t:Dictionary,farm:Dictionary)->int:
	var n=0
	for mill in _finished_buildings(t,"mill"):
		if mill.p.distance_to(farm.p)<=320.0:n+=1
	return n

func farm_food_per_minute(t:Dictionary,farm:Dictionary)->int:
	var workers=0
	for u in t.people:
		if u.kind=="worker" and int(u.get("labor",-1))==2 and u.get("site",null)!=null and u.site.get("id",-1)==farm.id:workers+=1
	var active=maxi(1,workers)
	return active*(12+_nearby_mill_count(t,farm)*6)

func _get_path(t:Dictionary,from:Vector2i,to:Vector2i)->PackedVector2Array:
	var sealed=[]
	if meadow:
		for side in teams:
			for gate in side.buildings:
				if gate.kind=="wall" and gate.get("gate",false) and gate.get("open",false) and gate.team!=t.id:
					field.set_solid(absolute(side.id,gate.tile),true)
					sealed.append(gate)
	var path:PackedVector2Array=t.route.get_point_path(absolute(t.id,from),absolute(t.id,to)) if meadow else t.route.get_point_path(from,to)
	for gate in sealed:field.set_solid(absolute(gate.team,gate.tile),false)
	return path

func go(t:Dictionary,u:Dictionary,dest:Vector2):
	u.target=dest
	var cur=cell(t.id,u.p)
	var requested_end=cell(t.id,dest)
	var end=requested_end
	if not walkable(t,cur):cur=near_tile(t,cur)
	if meadow:
		# A direct order can cross a closed gate even when the navigation graph
		# finds a longer route around the wall. Detect that segment explicitly so
		# automatic gates respond to the player's intended path immediately.
		for gate in t.buildings:
			if u.kind=="worker" and u.task in ["travel","labor","return"]:continue
			if gate.kind!="wall" or not gate.get("gate",false) or gate.get("open",false) or not gate.get("auto_gate",false) or gate.build<1.0:continue
			var closest=Geometry2D.get_closest_point_to_segment(gate.p,u.p,dest)
			if closest.distance_to(gate.p)<72.0 and u.p.distance_to(dest)>96.0:
				gate.open=true
				gate.passage_until=elapsed+2.4
				field.set_solid(absolute(t.id,gate.tile),false)
				rebuild_paths(t)
	# Try the requested destination first. A closed gate makes this path fail,
	# which is the signal used below to open automatic gates before choosing a
	# nearby fallback tile for occupied buildings.
	var path:PackedVector2Array=[]
	var probe_gate=walkable(t,requested_end)
	if probe_gate:path=_get_path(t,cur,requested_end)
	if path.is_empty() and meadow and probe_gate:
		# A closed automatic gate can be the only missing edge in an otherwise
		# valid route. Open candidate gates, rebuild the grid, and try the real
		# destination again. This makes worker and military pathing reopen a gate
		# after it has already completed one passage.
		for gate in t.buildings:
			if u.kind=="worker" and u.task in ["travel","labor","return"]:continue
			if gate.kind!="wall" or not gate.get("gate",false) or gate.get("open",false) or not gate.get("auto_gate",false):continue
			gate.open=true
			gate.passage_until=elapsed+2.4
			field.set_solid(absolute(t.id,gate.tile),false)
			path=_get_path(t,cur,requested_end)
			if path.is_empty():
				end=near_tile(t,requested_end,u.p)
				path=_get_path(t,cur,end)
			if not path.is_empty():break
	if path.is_empty():
		if not walkable(t,end):
			end=near_tile(t,end,u.p)
			dest=spot(t.id,end)
		path=_get_path(t,cur,end)
	if path.size()>1:path.remove_at(0)
	if path.is_empty():
		u.path.clear()
		u.repath=true
		return
	else:path[path.size()-1]=dest
	u.path=path
	u.repath=false

func _walk(u:Dictionary,dt:float,speed:float)->bool:
	u.walk=false
	if u.path.is_empty():
		# Buildings occupy their destination tile, so workers stop at the
		# nearest walkable tile and may remain roughly one tile away.
		if u.target==null or u.p.distance_to(u.target)<96.0:return true
		u.stuck+=dt
		if u.stuck>=0.85:
			u.stuck=0.0
			u.repath=true
		return false
	var before=u.p
	var gap:Vector2=u.path[0]-u.p
	if absf(gap.x)>1:u.face=signf(gap.x)
	if u.kind=="lord":
		u.riding=(0 if gap.x>0 else 5) if absf(gap.x)>absf(gap.y)*0.7 else (10 if gap.y>0 else 14)
	u.p=u.p.move_toward(u.path[0],dt*speed)
	if u.p.distance_to(u.path[0])<1:u.path.remove_at(0)
	if u.p.distance_to(before)<0.18:
		u.stuck+=dt
	else:
		u.stuck=maxf(0.0,u.stuck-dt*2.0)
	if u.stuck>0.85:
		u.path.clear()
		u.stuck=0.0
		u.repath=true
		return false
	u.walk=true
	return u.path.is_empty()

func _pose(u:Dictionary,anim:String):
	if u.anim!=anim:
		u.anim=anim
		u.anim_time=0.0

func emit(k:String,p:Vector2,life:=0.65,txt:="",team:=-1,end:=Vector2.ZERO):
	effects.append({"kind":k,"p":p,"age":0.0,"life":life,"text":txt,"team":team,"end":end})

func notice(txt:String,team:=-1):
	notices.push_front({"text":txt,"age":0.0,"team":team})
	if notices.size()>4:notices.pop_back()

func audio(k:String):
	if not sounds.has(k):sounds.append(k)

func _assign_formation(t:Dictionary):
	var n=0
	for u in t.people:
		if u.kind not in R.TROOPS or u.away:continue
		var a=TAU*(n%6)/6.0
		var r=55+38*int(n/6)
		u.personal=Vector2(cos(a),sin(a))*r
		u.next=0
		n+=1


func price(t:Dictionary,k:String)->Array:
	var definition=Content.get_unit_def(str(k))
	if definition!=null:
		var unit_cost:Array=definition.cost.duplicate()
		if t.race==0 and str(k)=="human_knight" and t.landmarks.get("human_knight_order",{}).get("state","")=="completed":unit_cost[0]=maxi(0,int(unit_cost[0])-2)
		if t.race==3 and unit_cost.size()>3 and unit_cost[3]>0:
			unit_cost[0]+=unit_cost[3]
			unit_cost[3]=0
		return unit_cost
	k=mechanic_key(k)
	if not R.COST.has(k):return []
	var c:Array=R.COST[k].duplicate()
	var n:int=t.tech[k]+1 if k in R.SKILLS else (t.level if k=="crown" else 1)
	for j in c.size():c[j]*=n
	if t.race==0 and t.landmarks.get("human_ironworks",{}).get("state","")=="completed" and k in ["outpost","house","farm","wood","mine","mill","market","camp","guard","bolt","school","beacon","wall"]:
		for j in c.size():c[j]=int(floor(float(c[j])*0.85))
	if t.race==0 and t.landmarks.get("human_knight_order",{}).get("state","")=="completed" and k=="raider":c[0]=maxi(0,c[0]-2)
	# Undead convert food production costs to coin at a fixed 1:1 rate.
	if t.race==3 and c.size()>3 and c[3]>0:
		c[0]+=c[3]
		c[3]=0
	return c

func landmark_price(id:String)->Array:
	var definition=Content.get_landmark_def(id)
	if definition==null:return []
	return [18,20,10,0] if int(definition.age)==2 else [36,40,20,0]

func army_supply(t:Dictionary)->int:
	var total:=0
	for u in t.people:
		if u.get("locked",false) and u.get("task","")=="train":continue
		if not u.away and not ["worker","lord"].has(u.kind): total+=unit_supply_for(t,u.get("content_id",u.kind))
	for tr in t.trains:
		total+=unit_supply_for(t,str(tr.get("role","sword")))
	return total

func unit_supply(k:String)->int:
	var definition=Content.get_unit_def(str(k))
	if definition!=null:return int(definition.supply)
	return int({"sword":1,"bow":1,"spear":1,"monk":1,"mage":2,"raider":1}.get(mechanic_key(k),1))

func unit_supply_for(t:Dictionary,k:String)->int:
	var value=unit_supply(k)
	if t.race==0 and str(k)=="human_colossus" and t.landmarks.get("human_royal_court",{}).get("state","")=="completed":return maxi(1,value-1)
	return value

func has_room_for(t:Dictionary,k:String)->bool:
	var queued:=0
	for item in t.train_queue:
		queued+=unit_supply_for(t,str(item.get("role","sword")))
	return army_supply(t)+queued+unit_supply_for(t,k)<=military_cap(t)

func credit_taxed_gold(t:Dictionary,amount:int)->int:
	var limit=maxi(1,military_cap(t))
	var ratio=float(army_supply(t))/float(limit)
	var offset:float=0.10 if t.race==0 and int(t.tech.get("human_royalty",0))>=3 else 0.0
	var first_threshold:float=0.60+offset
	var second_threshold:float=0.85+offset
	var bp:int=10000 if ratio<=first_threshold else (8500 if ratio<=second_threshold else 7000)
	var scaled=amount*bp+int(t.get("upkeep_remainder",0))
	var credit=scaled/10000
	t.upkeep_remainder=scaled%10000
	t.res[0]+=credit
	return credit

func can(t:Dictionary,k:String)->String:
	var requested:=str(k)
	var definition=Content.get_unit_def(requested)
	k=mechanic_key(requested)
	if winner>=0:return "战斗已经结束"
	if requested in R.ALL_LANDMARK_KEYS:
		var landmark=Content.get_landmark_def(requested)
		if landmark==null:return "未知地标"
		if int(landmark.race)!=t.race:return "该地标不属于当前种族"
		var target_age:=int(landmark.age)
		if t.age+1!=target_age:return "需要先完成上一时代"
		if t.landmark_build!=null:return "已有地标施工中"
		var age_key:=str(target_age)
		if t.landmark_choice.has(age_key) and str(t.landmark_choice[age_key])!=requested:return "该时代已锁定另一座地标"
		if t.landmarks.get(requested,{}).get("state","") in ["completed","constructing"]:return "该地标已经在施工"
		var landmark_bill=landmark_price(requested)
		for j in landmark_bill.size():
			if t.res[j]<landmark_bill[j]:return "%s还缺 %d"%[R.RESOURCE[j],landmark_bill[j]-t.res[j]]
		return ""
	if k=="recruit":return "流民招募已移除"
	if t.race==0 and k in R.SKILLS:return "人类使用 V2 科技线"
	if t.cool.get(k,0.0)>0.0:return "冷却还剩 %.1f 秒"%t.cool[k]
	if definition!=null:
		if int(definition.race)!=t.race:return "该单位不属于当前种族"
		var era:int=t.age if t.race==0 else t.level
		if era<int(definition.age):return "需要时代 %d"%int(definition.age)
		if count(t,str(definition.required_building))<=0:return "需要"+R.NAME.get(str(definition.required_building),str(definition.required_building))
		for extra in definition.get("extra_buildings",[]):
			if count(t,str(extra))<=0:return "需要"+R.NAME.get(str(extra),str(extra))
	var progression:int=t.age if t.race==0 else t.level
	if R.BUILD_LEVEL.has(k) and progression<R.BUILD_LEVEL[k]:return "需要时代 %d"%R.BUILD_LEVEL[k]
	if R.TROOP_LEVEL.has(k) and progression<R.TROOP_LEVEL[k]:return "需要时代 %d"%R.TROOP_LEVEL[k]
	if k in R.SKILLS and t.race!=0 and t.tech[k]>=3:return "已经升至顶级"
	if k in ["human_engineering","human_military_discipline","human_royalty"]:
		if t.race!=0:return "只有人类可以研究 V2 科技"
		if t.tech.get(k,0)>=3:return "已经升至顶级"
		var tech_level:int=int(t.tech.get(k,0))+1
		var tech_age:int=tech_level
		if t.age<tech_age:return "需要时代 %d"%tech_age
	if k=="final_verdict":
		if t.tech.get("final_verdict",0)>=1:return "已经完成终潮裁决研究"
		var final_age:int=t.age if t.race==0 else t.level
		if final_age<3 or count(t,"school")==0:return "需要 III 级大厅和魔法学院"
	if k=="crown" and t.level>=3:return "已经升至顶级"
	if k=="trade" and count(t,"market")==0:return "先建一座市场"
	if k=="repair" and _injured(t)==null:return "建筑均完好"
	if k=="recruit":
		if t.lord.away:return "领主正在休养"
		if t.recruit!=null:return "领主正在招募"
		if t.wanderers.is_empty():return "等待流民到来"
		if not has_room(t):return "请先建民居增加人口"
	if definition!=null or k in R.TROOPS:
		var required_building:String=str(definition.required_building) if definition!=null else ("school" if k in ["monk","mage"] else "camp")
		if count(t,required_building)<=0:return "需要"+R.NAME.get(required_building,required_building)
		if not has_room_for(t,requested):return "供给不足，请先建造民居或提高大厅等级"
		if t.trains.size()+t.train_queue.size()>=8:return "训练队列已满"
		if definition==null and k in ["monk","mage"] and count(t,"school")==0:return "请先建魔法学院"
	if k in ["meteor","thunder"]:
		if t.cast!=null:return "已有技能正在蓄力"
		var spell_tech:int=t.tech.get("human_royalty",0) if t.race==0 else t.tech.get("arcana",0)
		var spell_age:int=t.age if t.race==0 else t.level
		if k=="thunder" and (spell_age<2 or spell_tech<1 or count(t,"school")==0):return "需要 II 级大厅、魔法建筑和王室 I 级"
		if k=="meteor" and (spell_age<3 or spell_tech<2 or count(t,"school")==0):return "需要 III 级大厅、魔法建筑和王室 II 级"
		if k=="meteor" and t.mana<60.0:return "需要 60 法力"
		if k=="thunder" and count(t,"bolt")==0:return "请先建雷塔"
	if k=="verdict":
		var era:int=t.age if t.race==0 else t.level
		if era<3 or count(t,"school")==0:return "需要 III 级大厅和魔法学院"
		if t.tech.get("final_verdict",0)<1 and not (t.race!=0 and t.tech.arcana>=3):return "需要完成终潮裁决研究"
		if t.mana<80.0:return "需要 80 法力"
	if k=="soulmist":
		if t.race!=3:return "只有亡灵可以施放魂雾术"
		if t.tech.arcana<1:return "需要完成魂雾术研究"
		if t.soul<30:return "需要 30 魂质"
		if t.mist_fields.size()>=2:return "场上最多同时存在两个魂雾区域"
	var bill=price(t,requested)
	for j in bill.size():
		if t.res[j]<bill[j]:return "%s还缺 %d"%[R.RESOURCE[j],bill[j]-t.res[j]]
	return ""

func spend(t:Dictionary,k:String):
	var cost=price(t,k)
	for j in cost.size():t.res[j]-=cost[j]

func build(t:Dictionary,k:String,c:Vector2i)->String:
	var err=can(t,k)
	if err=="":err=check_site(t,k,c)
	if err!="":return err
	spend(t,k)
	var b=_make(t,k,c)
	rebuild_paths(t)
	if meadow:
		for side in teams:
			if side.id!=t.id:troops.reroute(self,side,b)
	emit("dust",b.p,0.42)
	if t.id==viewer:audio("build")
	# Elves grow a planted tree building through three visible stages. Undead
	# buildings rise from the dead veil through an interruptible underground
	# channel. Neither path consumes a worker, and both are deterministic.
	if t.race==1 and k in ["wood","farm","school"]:
		t.tree_queue.append({"b":b,"remain":12.0,"stage":1})
		return ""
	if t.race==3:
		t.underground_queue.append({"b":b,"remain":9.0})
		return ""
	# Preempt the nearest outward trip, never lose carried goods.
	var builder=null
	var least=INF
	for u in t.people:
		if u.kind!="worker" or u.task in ["build","return","escape","train","mend","safe"]:continue
		var dist=u.p.distance_squared_to(b.p)
		if dist<least:
			builder=u
			least=dist
	if builder!=null:_construct(t,builder,b)
	return ""

func build_wall(t:Dictionary,tiles:Array)->String:
	var err=check_wall(t,tiles)
	if err!="":return err
	var cost=R.COST["wall"]
	for j in cost.size():t.res[j]-=cost[j]*tiles.size()
	for c in tiles:
		var b=_make(t,"wall",c,false)
		b.wall_axis=Vector2i(1,0) if tiles.size()<2 else Vector2i(signi(tiles[-1].x-tiles[0].x),signi(tiles[-1].y-tiles[0].y))
		if t.race==3:
			# Undead foundations are raised through the underground channel. No
			# worker is assigned, including for compatibility wall commands.
			t.underground_queue.append({"b":b,"remain":9.0})
	# Place all sites first, then assign available farmers. This makes a
	# dragged wall read as one construction job while preserving per-tile
	# progress and deterministic LAN simulation.
	rebuild_paths(t)
	if t.race!=3:
		for u in t.people:
			if u.kind=="worker" and u.task not in ["build","return","escape","train","mend","safe"]:
				_find_job(t,u)
	for side in teams:
		if side.id!=t.id:rebuild_paths(side)
	emit("dust",spot(t.id,tiles[0]),0.42)
	if t.id==viewer:audio("build")
	return ""

func make_gate(t:Dictionary,b:Dictionary)->String:
	if not meadow:return "草地地图才能建造城门"
	if b==null or b.kind!="wall" or b.team!=t.id:return "请选择己方城墙"
	# A foundation can be converted while the farmer is still building it.
	# This mirrors the wall workflow in Age of Empires IV: the selected tile
	# keeps its construction job, then finishes as the chosen gate piece.
	if b.get("gate",false):return "这格已经是城门"
	var gate_cost=[0,2,1,0]
	for j in gate_cost.size():
		if t.res[j]<gate_cost[j]:return "%s还缺 %d"%[R.RESOURCE[j],gate_cost[j]-t.res[j]]
	for j in gate_cost.size():t.res[j]-=gate_cost[j]
	b.gate=true
	b.open=true
	b.auto_gate=true
	b.passage_until=elapsed+2.0
	field.set_solid(absolute(t.id,b.tile),false)
	rebuild_paths(t)
	emit("ring",b.p,0.7,"",t.id)
	return ""

func toggle_gate(t:Dictionary,b:Dictionary):
	if not meadow or b==null or not b.get("gate",false):return
	b.open=not b.get("open",false)
	if b.open:
		b.passage_until=elapsed+2.4 if b.get("auto_gate",false) else 0.0
	else:
		b.auto_gate=false
		b.passage_until=0.0
	field.set_solid(absolute(t.id,b.tile),not b.open)
	rebuild_paths(t)
	notice("城门已"+("开启" if b.open else "关闭"),t.id)

func toggle_gate_auto(t:Dictionary,b:Dictionary):
	if not meadow or b==null or not b.get("gate",false):return
	b.auto_gate=not b.get("auto_gate",false)
	if b.auto_gate:
		if not b.open:
			b.open=true
			field.set_solid(absolute(t.id,b.tile),false)
			rebuild_paths(t)
		b.passage_until=elapsed+2.4
	else:b.passage_until=0.0
	notice("城门自动开门" if b.auto_gate else "城门自动开门已关闭",t.id)

func _injured(t:Dictionary):
	var lowest=1.0
	var found=null
	for b in t.buildings:
		if b.build<1:continue
		var value=float(b.hp)/b.max
		if value<lowest:
			found=b
			lowest=value
	return found

func _closest(t:Dictionary,list:Array,point:Vector2=Vector2.INF):
	if point==Vector2.INF:point=t.lord.p
	var found=null
	var d=INF
	for u in list:
		var dist=point.distance_squared_to(u.p)
		if dist<d:
			d=dist
			found=u
	return found

func command(t:Dictionary,k:String,target=null)->String:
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
	elif definition!=null or k in R.TROOPS:
		# All four races use the same paid production queue. A training order
		# reserves military population and leaves civilian workers untouched.
		spend(t,requested)
		t.train_queue.append({"role":requested if definition!=null else k,"summon":t.race in [1,3]})
		_train(t,0.0)
		if t.id==viewer:
			notice(unit_label(t,requested if definition!=null else k)+"已加入训练队列",t.id)
		if t.id==viewer:audio("coin")
		return ""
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
	elif k in R.ALL_LANDMARK_KEYS:return start_landmark(t,k,target)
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
	if u.kind=="lord":return Tactics.FIGHTER
	var definition=Content.get_unit_def(str(u.get("content_id","")))
	if definition!=null:return [int(definition.hp),int(definition.attack),int(definition.attack_range),float(definition.attack_interval),int(definition.speed)]
	return R.SOLDIER.get(str(u.kind),R.SOLDIER["sword"]).duplicate()

func enqueue_research(t:Dictionary,k:String)->String:
	var requested:=str(k)
	if requested in R.SKILLS and t.race==0:return "人类使用 V2 科技线"
	if requested in ["human_engineering","human_military_discipline","human_royalty"] and t.race!=0:return "只有人类可以研究 V2 科技"
	if requested=="final_verdict":
		var final_reason=can(t,"final_verdict")
		if final_reason!="":return final_reason
	elif requested not in R.SKILLS and requested not in ["human_engineering","human_military_discipline","human_royalty"]:return "未知研究"
	var key:=requested
	if requested=="legacy_arcana":key="arcana"
	var current_level:int=int(t.tech.get(key,0))
	var max_level:int=1 if requested=="final_verdict" else 3
	if current_level>=max_level:return "已经升至顶级"
	var total=int(t.research_queue.size())+(1 if t.research!=null else 0)
	if total>=4:return "研究队列已满"
	var next_level:int=current_level+1
	for item in t.research_queue:
		if str(item.get("line",""))==key:next_level=maxi(next_level,int(item.get("level",0))+1)
	if t.research!=null and str(t.research.get("line",""))==key:
		next_level=maxi(next_level,int(t.research.get("level",0))+1)
	if next_level>max_level:return "已经升至顶级"
	var definition=Content.get_tech_def(requested)
	var bill:Array
	var duration:float
	if definition!=null:
		var base:Array=definition.get("base_cost",[0,0,0,0]).duplicate()
		bill=[]
		for value in base:bill.append(int(value)*next_level if requested!="final_verdict" else int(value))
		var times:Array=definition.get("research_time",[60])
		duration=float(times[mini(next_level-1,times.size()-1)])
	else:
		bill=price(t,key)
		duration=25.0+15.0*(next_level-1)
	for j in bill.size():
		if t.res[j]<bill[j]:return "%s还缺 %d"%[R.RESOURCE[j],bill[j]-t.res[j]]
	for j in bill.size():t.res[j]-=bill[j]
	var entry={"line":key,"id":requested,"level":next_level,"remain":duration,"total":duration}
	if t.research==null:t.research=entry
	else:t.research_queue.append(entry)
	if t.id==viewer:notice(str(definition.get("name",R.NAME.get(key,key)) if definition!=null else R.NAME.get(key,key))+"已入队 · %.0f 秒"%duration,t.id)
	var hall=first(t,"hall")
	if hall!=null:emit("ring",hall.p,0.8,"",t.id)
	return ""

func _advance_research(t:Dictionary,dt:float):
	if t.research==null and not t.research_queue.is_empty():t.research=t.research_queue.pop_front()
	if t.research==null:return
	t.research.remain-=dt
	if t.research.remain>0:return
	var line:=str(t.research.line)
	var level:=int(t.research.level)
	t.tech[line]=maxi(int(t.tech.get(line,0)),level)
	if line=="human_engineering" and level==2:
		for b in t.buildings:
			b.max=roundi(float(b.max)*1.15)
			b.hp=min(b.max,roundi(float(b.hp)*1.15))
	if t.id==viewer:notice(R.NAME.get(line,line)+" · 等级 %d 完成"%level,t.id)
	emit("ring",first(t,"hall").p,0.8,"",t.id)
	t.research=null
	if not t.research_queue.is_empty():t.research=t.research_queue.pop_front()

func _landmark_site(t:Dictionary,id:String)->Vector2i:
	var choices=[]
	for xx in range(-7,9):
		for yy in range(-5,5):
			var c=R.adapt(t.id,Vector2i(xx,yy),R.area(id))
			if check_site(t,id,c,false)!="":continue
			choices.append([spot(t.id,c,R.area(id)).distance_to(t.base),c])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	return choices[0][1] if not choices.is_empty() else Vector2i(999,999)

func build_landmark(t:Dictionary,id:String,c:Vector2i)->String:
	var definition=Content.get_landmark_def(id)
	if definition==null:return "未知地标"
	var err=can(t,id)
	if err!="":return err
	err=check_site(t,id,c)
	if err!="":return err
	var target_age:=int(definition.age)
	var age_key:=str(target_age)
	var cost=landmark_price(id)
	for i in cost.size():
		t.res[i]-=cost[i]
	var b=_make(t,id,c,false)
	t.landmark_choice[age_key]=id
	t.landmarks[id]={"id":id,"state":"constructing","remain":5.5,"building_id":b.id,"tile":c}
	t.landmark_build=id
	rebuild_paths(t)
	if t.race==1:
		# Elven landmarks grow through the same autonomous nature channel as
		# their living buildings because this race has no worker units.
		t.tree_queue.append({"b":b,"remain":5.5,"stage":1})
		return ""
	if t.race==3:
		# Landmarks follow the undead self-construction rule as well. The
		# foundation is raised by the underground queue and never reserves a
		# human worker.
		t.underground_queue.append({"b":b,"remain":9.0})
		return ""
	var builder=null
	var least=INF
	for u in t.people:
		if u.kind!="worker" or u.task in ["build","return","escape","train","mend","safe"]:continue
		var dist=u.p.distance_squared_to(b.p)
		if dist<least:
			builder=u
			least=dist
	if builder!=null:_construct(t,builder,b)
	if meadow:
		for side in teams:
			if side.id!=t.id:troops.reroute(self,side,b)
	emit("dust",b.p,0.42)
	if t.id==viewer:audio("build")
	return ""

func start_landmark(t:Dictionary,id:String,target=null)->String:
	var c:Vector2i
	if target==null:
		c=_landmark_site(t,id)
	else:
		c=target if target is Vector2i else Vector2i(target)
	if c==Vector2i(999,999):return "没有可用的地标地基"
	return build_landmark(t,id,c)

func _advance_landmark(t:Dictionary,dt:float):
	if t.landmark_build==null:return
	var id:String=t.landmark_build
	var state=t.landmarks.get(id,null)
	if state==null:
		t.landmark_build=null
		return
	var building=null
	var building_id=int(state.get("building_id",0))
	for candidate in t.buildings:
		if int(candidate.get("id",0))==building_id:
			building=candidate
			break
	if building==null or building.get("hp",0)<=0:
		t.landmark_build=null
		t.landmark_choice.erase(str(Content.get_landmark_def(id).age))
		t.landmarks.erase(id)
		return
	state.remain=maxf(0.0,float(state.get("remain",5.5))-dt)
	if building.build<1.0:return
	state.state="completed"
	var completed_age:=int(Content.get_landmark_def(id).age)
	t.age=completed_age
	# Legacy races use `level` for building and unit gates. Their landmark
	# choice advances that shared progression value just like human `age`.
	if t.race!=0:t.level=maxi(t.level,completed_age)
	t.landmark_build=null
	t.landmarks[id]=state
	if t.id==viewer:notice(R.NAME.get(id,id)+"完成 · "+R.RACE_NAMES[t.race]+"进入时代 "+str(t.age),t.id)

func _construct(t:Dictionary,u:Dictionary,b:Dictionary):
	u.site=b
	b.builder=u.id
	u.task="build"
	u.work=0.0
	go(t,u,b.p)

func _pick_work(t:Dictionary,u:Dictionary)->int:
	# When the army is trained from residents, remaining workers fill missing jobs.
	var busy=[0,0,0,0]
	for v in t.people:
		if v.kind=="worker" and v.id!=u.id and not v.locked and v.task in ["travel","labor","return"]:
			busy[v.labor]+=1
	var best=-INF
	var selected=0
	var demand=[85,55,50+t.army*4,85]
	for i in 4:
		var supply:int=t.res[[1,2,3,0][i]]
		var urgency=clampf((float(demand[i])-supply)/demand[i],-0.55,1.0)
		var weight=1.0+urgency*0.8+(0.16 if i==u.labor else 0.0)
		var focus_index={"wood":0,"ore":1,"food":2,"gold":3}.get(str(t.get("labor_focus","balanced")),-1)
		if i==focus_index:weight*=1.35
		if i==2 and count(t,"farm")==0:weight*=0.44
		var rank=weight/(1.0+busy[i]*1.35)
		if rank>best:
			best=rank
			selected=i
	return selected

func _find_job(t:Dictionary,u:Dictionary):
	if t.race!=3:
		for b in t.buildings:
			if b.build<1.0 and b.builder==0:
				_construct(t,u,b)
				return
		# Route a real resident with a hammer to the most urgent eligible repair.
		var injured=null
		for b in t.buildings:
			if b.build<1.0 or b.hp>=b.max or b.builder!=0 or elapsed-b.last_hit<=4.0:continue
			if injured==null or float(b.hp)/b.max<float(injured.hp)/injured.max:injured=b
		if injured!=null:
			injured.builder=u.id
			u.site=injured
			u.task="mend"
			u.work=0
			go(t,u,injured.p)
			return
	u.labor=_pick_work(t,u)
	var k:String=R.WORK[u.labor]
	u.dropoff=null
	if k=="wood":
		var trees=_resource_nodes(t,"tree")
		u.site=_closest(t,trees,u.p) if not trees.is_empty() else null
		u.dropoff=_nearest_dropoff(t,"wood",u.site.p if u.site!=null else t.base)
	elif k=="mine":
		var ore_nodes=_resource_nodes(t,"ore")
		u.site=_closest(t,ore_nodes,u.p) if not ore_nodes.is_empty() else null
		u.dropoff=_nearest_dropoff(t,"mine",u.site.p if u.site!=null else t.base)
	elif k=="farm":
		var farms=_finished_buildings(t,"farm")
		u.site=_closest(t,farms,u.p) if not farms.is_empty() else null
		u.dropoff=_nearest_dropoff(t,"mill",u.site.p if u.site!=null else t.base)
	else:
		u.site=first(t,"market")
		if meadow:u.site=first(t,"market") if first(t,"market") else (t.sources[1] if t.sources.size()>1 else first(t,"hall"))
		if u.site!=null:u.dropoff=first(t,"hall")
	if u.site==null:u.site=t.sources[u.labor] if u.labor<t.sources.size() else first(t,"hall")
	if u.site.has("hp") and u.site.get("hp",0)<=0:
		# Forage at the village edge while the assigned source is in ruins.
		u.site={"p":spot(t.id,near_tile(t,R.adapt(t.id,Vector2i(-1,4)))),"kind":"forage"}
	u.task="travel"
	go(t,u,u.site.p)
	u.work=rng.randf_range(1.8,3.0)

func _worker(t:Dictionary,u:Dictionary,dt:float):
	if u.locked:return
	if not t.threats.is_empty():
		var threat=_closest(t,t.threats,u.p)
		if threat and u.p.distance_to(threat.p)<124 and u.task not in ["escape","safe"]:
			if u.task in ["build","mend"]:u.site.builder=0
			u.task="escape"
			go(t,u,first(t,"hall").p)
	if u.task=="safe":
		if not t.threats.is_empty() and u.hold>0:return
		u.task="return" if u.cargo>=0 else "idle"
		u.safe=false
	if u.task=="idle":_find_job(t,u)
	if u.repath:
		u.repath=false
		if u.target!=null:
			go(t,u,u.target)
		if u.path.is_empty() and u.target!=null and u.p.distance_to(u.target)>=64.0:
			if u.task in ["build","mend"] and u.site!=null:
				u.site.builder=0
			u.task="wait"
			u.hold=0.8
			return
	# A construction footprint is solid, so the final path node can stop one
	# tile away from its centre. Treat that hammering distance as arrival to
	# prevent large buildings from endlessly repathing at exactly 96 px.
	var construction_range:=180.0
	if u.site!=null and u.site.get("kind","") in ["wood","mine","mill"]:construction_range=240.0
	var arrived:bool=(u.task in ["build","mend"] and u.site!=null and u.p.distance_to(u.site.p)<=construction_range) or _walk(u,dt,110.0+5*t.tech.wealth)
	var tool=["axe","pickaxe","knife",""][u.labor]
	if not arrived:
		var anim="run"
		if u.task in ["build","mend"]:anim+="_hammer"
		elif u.task=="return" and u.cargo>=0:anim+="_"+["gold","wood","gold","meat"][u.cargo]
		elif u.task=="travel" and tool!="":anim+="_"+tool
		_pose(u,anim)
		return
	if u.task=="escape":
		u.hold=4
		u.safe=true
		u.task="safe"
		return
	if u.task=="mend":
		var b=u.site
		_pose(u,"interact_hammer")
		u.work-=dt
		if u.work<=0 and b.hp>0 and elapsed-b.last_hit>=3:
			b.hp=mini(b.max,b.hp+12)
			u.work=0.75
			emit("dust",u.p-Vector2(0,22),0.35)
		if b.hp<=0 or b.hp>=b.max or elapsed-b.last_hit<3:
			b.builder=0
			u.task="idle"
		return
	if u.task=="build":
		var b=u.site
		if b.hp<=0 or b.build>=1:
			u.task="idle"
			return
		_pose(u,"interact_hammer")
		var before:int=int(b.build*10)
		var step=dt/(2.7 if b.kind=="wall" else 5.5)
		b.build=minf(b.build+step,1.0)
		if int(b.build*10)>before:
			emit("dust",b.p+Vector2(rng.randf_range(-24,24),7),0.38)
			b.hp=mini(b.max,b.hp+int(b.max*0.075))
		if b.build>=1.0:
			b.builder=0
			b.hp=b.max
			if b.kind=="wall":
				# A gate remains a passage after its masonry completes.  A plain
				# wall becomes solid at the end of construction.
				field.set_solid(absolute(t.id,b.tile),not b.get("gate",false) or not b.get("open",false))
				rebuild_paths(t)
				for side in teams:
					if side.id!=t.id:rebuild_paths(side)
			t.count[b.kind]=count(t,b.kind)+1
			t.jobs_done+=1
			u.task="idle"
			if t.id==viewer:
				notice(R.NAME[b.kind]+" 已落成",viewer)
				audio("finish")
			emit("ring",b.p,0.8,"",t.id)
		return
	if u.task=="travel" or u.task=="labor":
		u.task="labor"
		_pose(u,"interact_"+tool if tool!="" else "idle")
		u.work-=dt
		if u.work<=0:
			u.cargo=[1,2,3,0][u.labor]
			u.task="return"
			var market=first(t,"market") if u.cargo==0 and not meadow else null
			var destination=market if market!=null else (u.dropoff if u.dropoff!=null and u.dropoff.get("hp",0)>0 else first(t,"hall"))
			go(t,u,destination.p if destination!=null else first(t,"hall").p)
			if tool=="knife" and u.site.has("field"):u.site.field=0.0
		return
	if u.task=="return":
		var res:int=u.cargo
		var mult=1.0+0.3*t.tech.wealth
		var base=[2,2,1,1][res]
		var bonus=0
		if res==3 and u.site!=null and u.site.get("kind","")=="farm":bonus=_nearby_mill_count(t,u.site)*1
		if u.site.kind=="forage":base=1
		var yield_amt=roundi(mult*(base+bonus))
		if res==0:credit_taxed_gold(t,yield_amt)
		else:t.res[res]+=yield_amt
		if t.id==viewer:emit("gain",u.p+Vector2(0,-50),1.1,"+%d"%yield_amt,res)
		u.cargo=-1
		u.dropoff=null
		u.task="idle"
		_pose(u,"idle")

func _train(t:Dictionary,dt:float):
	# Drain paid production orders into the correct building type. Camp and
	# school slots are independent, while the shared queue preserves click
	# order. Civilian workers stay civilians during the whole process.
	var started:=true
	while started and not t.train_queue.is_empty():
		started=false
		var queued:Dictionary=t.train_queue[0]
		var train_def=Content.get_unit_def(str(queued.role))
		var required_building:String=str(train_def.required_building) if train_def!=null else ("school" if str(queued.role) in ["monk","mage"] else "camp")
		var building=null
		for candidate in t.buildings:
			if candidate.kind!=required_building or candidate.build<1:continue
			var busy=false
			for tr in t.trains:
				if tr.get("building_id",tr.get("camp_id",-1))==candidate.id:
					busy=true
					break
			if not busy:
				building=candidate
				break
		if building==null:break
		t.trains.append({"role":queued.role,"remain":float(train_def.train_time if train_def!=null else 4.0),"building_id":building.id,"camp_id":building.id,"summon":queued.get("summon",false)})
		t.train_queue.pop_front()
		started=true
	for tr in t.trains.duplicate():
		var building=null
		for candidate in t.buildings:
			if candidate.id==tr.get("building_id",tr.get("camp_id",-1)):
				building=candidate
				break
		if building==null or building.get("hp",0)<=0 or building.build<1.0:
			t.trains.erase(tr)
			continue
		tr.remain-=dt
		if tr.remain>0:continue
		var muster=building.rally
		var u=unit(t,str(tr.role),building.p)
		u.task="patrol"
		t.trains.erase(tr)
		_assign_formation(t)
		if muster!=null:troops.send(self,t,[u],"march",muster)
		emit("ring",u.p,0.6,"",t.id)
		if t.id==viewer:
			notice(unit_label(t,tr.role)+" 已编入守军",viewer)
			audio("finish")

func cancel_training(t:Dictionary,index:int)->String:
	# The visible queue is ordered with active camp jobs first, followed by
	# paid orders waiting for an available camp. Cancelling either entry removes
	# the reservation and refunds its quoted production cost in full.
	if index<0:return "无效的训练队列项"
	var role:String=""
	if index<t.trains.size():
		var active:Dictionary=t.trains[index]
		role=str(active.get("role","sword"))
		t.trains.remove_at(index)
	else:
		var queued_index:int=index-t.trains.size()
		if queued_index<0 or queued_index>=t.train_queue.size():return "训练队列项已失效"
		var queued:Dictionary=t.train_queue[queued_index]
		role=str(queued.get("role","sword"))
		t.train_queue.remove_at(queued_index)
	var refund:=price(t,role)
	for j in refund.size():t.res[j]+=refund[j]
	if t.id==viewer:
		notice("已取消训练 · "+unit_label(t,role),t.id)
		audio("coin")
	return ""

func _lord(t:Dictionary,u:Dictionary,dt:float):
	if t.recruit==null:
		troops.move(self,t,u,dt)
		return
	_walk(u,dt,255)
	if u.p.distance_to(t.recruit.p)<52:
		var v=unit(t,"worker",t.recruit.p)
		v.labor=(t.villagers-1)%4
		t.wanderers.erase(t.recruit)
		t.recruit=null
		t.minion_time=12
		u.anchor=u.p
		u.cmd="hold"
		emit("coin",u.p,0.8,"",t.id,v.p)
		if t.id==viewer:
			audio("finish")
			notice("流民加入 · 居民 %d 人"%t.villagers,viewer)

func direct(t:Dictionary,p:Vector2)->bool:
	if ground(t.id,cell(t.id,p)):
		if t.recruit!=null:
			t.res[0]+=6
			t.recruit=null
		go(t,t.lord,p)
		emit("ring",p,0.4,"",t.id)
		return true
	return false


func tower(t:Dictionary):
	var available=[]
	for b in t.buildings:
		if b.kind=="bolt" and b.build>=1 and b.hp>0:available.append(b)
	return _closest(t,available,CENTER)

func _flight(p:Vector2)->float:
	return maxf(0.25,p.distance_to(CENTER)/615.0)

func power(t:Dictionary,k:String)->int:
	var spell_level:int=t.tech.get("human_royalty",0) if t.race==0 else t.tech.get("arcana",0)
	var arc:float=1.0+spell_level*0.20
	if "tide_lens" in t.items:arc*=1.08
	if k=="thunder":return roundi((88+min(3,count(t,"bolt"))*12)*arc)
	if k=="meteor":return roundi((141+min(2,count(t,"school"))*24)*arc)
	if k=="verdict":return maxi(1,roundi(full*0.08))
	return 0

func travel(t:Dictionary,k:String)->float:
	if k=="meteor":return 1.1
	if k=="verdict":return 1.2
	var b=tower(t)
	return _flight(b.p-Vector2(0,124)) if b!=null else 0.0

func _cast(t:Dictionary,k:String):
	var source=tower(t) if k=="thunder" else first(t,"hall")
	var wait=0.9 if k=="thunder" else (2.2 if k=="meteor" else 2.5)
	if k=="meteor":t.mana-=60.0
	if k=="verdict":t.mana-=80.0
	t.cool[k]=14.0 if k=="thunder" else (24.0 if k=="meteor" else 120.0)
	var speed=travel(t,k)
	t.cast={"kind":k,"origin":source,"team":t.id,"time":wait,"total":wait,
		"travel":speed,"power":power(t,k),"end":elapsed+wait+ceili(speed/R.STEP)*R.STEP}
	if t.id==viewer or phase==3:audio("charge")

func _interrupt(t:Dictionary):
	if t.cast==null:return
	var kind=t.cast.kind
	t.cool[kind]=30.0 if kind=="verdict" else minf(6.0,t.cool[kind])
	if kind=="meteor":t.mana=minf(100,t.mana+35)
	if kind=="verdict":t.mana=minf(100,t.mana+40)
	emit("burst",t.cast.origin.p-Vector2(0,86),0.6)
	t.cast=null
	notice(R.LORDS[t.id]+"的"+R.NAME[kind]+"被打断",t.id)

func missile(i:int,k:String,origin:Vector2,hit:Vector2,dmg:int,duration:float,enemy=null):
	var flight=ceili(duration/R.STEP)
	shots.append({"kind":k,"team":i,"start":origin,"p":origin,"end":hit,"pow":dmg,"duration":flight*R.STEP,
		"eta":(turn+flight)*R.STEP,"born":turn,"due":turn+flight,"age":0.0,"enemy":enemy,"id":_new_id()})

func _rank(a:Dictionary,b:Dictionary)->bool:
	if a.due!=b.due:return a.due<b.due
	if a.team!=b.team:return priority[a.team]<priority[b.team]
	return a.id<b.id

func _projectiles(dt:float):
	var due=[]
	for s in shots:
		s.age=(turn-s.born)*R.STEP
		var f=clampf(s.age/s.duration,0,1)
		if s.enemy!=null:s.end=s.enemy.p-Vector2(0,24)
		s.p=s.start.lerp(s.end,f)
		if s.kind in ["arrow","bow"]:s.p.y-=sin(f*PI)*(57 if s.enemy==null else 20)
		if turn>=s.due:due.append(s)
	if due.is_empty():return
	due.sort_custom(_rank)
	for s in due:
		shots.erase(s)
		if s.enemy!=null:
			if s.enemy.hp>0:troops.hit(self,s.enemy,s.pow,s.team)
		elif winner<0:
			_hurt_boss(s)

func _hurt_boss(s:Dictionary):
	var t=teams[s.team]
	var dmg=mini(boss,s.pow)
	if s.kind=="verdict":
		# The final spell has a deterministic execution line and a fixed
		# percentage hit outside that line.
		dmg=boss if boss*100<=full*12 else mini(boss,roundi(full*0.08))
	boss-=dmg
	t.score+=dmg
	t.best=maxi(t.best,dmg)
	t.income+=dmg*0.026
	t.mana=minf(100.0,t.mana+dmg*0.045)
	if t.income>=1:
		t.res[0]+=int(t.income)
		t.income-=int(t.income)
	red_flash=0.12
	var big=s.kind in ["meteor","thunder","verdict"]
	if big:
		shake=0.34
		audio("blast" if s.kind in ["meteor","verdict"] else "spark")
	emit("burst" if s.kind in ["meteor","verdict"] else "bolt",s.end,0.52,"",s.team)
	emit("damage" if not big else "crit",s.end+Vector2((s.team%2*2-1)*35,-50+28*int(s.team/2)),0.94,str(dmg),s.team)
	logbook.push_front({"when":elapsed,"kind":s.kind,"team":s.team,"amount":dmg,"hp":boss})
	if logbook.size()>12:logbook.pop_back()
	var ratio=float(boss)/full
	var next=3 if ratio<=0.1 else (2 if ratio<=0.3 else (1 if ratio<=0.7 else 0))
	if next>phase:
		phase=next
		enrage_until=elapsed+2.5
		audio("alarm")
		notice("巨兽进入"+R.PHASE[phase]+"阶段")
		next_wave=minf(next_wave,elapsed+7)
	if boss<=0:
		winner=s.team
		lethal=s.kind
		audio("win" if winner==viewer else "loss")
		shake=0.65

func _struck(m:Dictionary,dmg:int,team:int):
	if m.hp<=0:return
	m.hp-=dmg
	m.flash=0.12
	emit("hit",m.p-Vector2(0,24),0.27,"",team)
	if m.hp>0:return
	var t=teams[m.target]
	make_corpse(m,team)
	monsters.erase(m)
	lookup.erase(m.id)
	t.threats.erase(m)
	t.kills+=1
	t.res[0]+=4 if m.kind=="tentacle" else 2
	if team>=0 and teams[team].race==3:teams[team].soul+=2 if m.kind=="tentacle" else 1
	t.mana=minf(100.0,t.mana+4)
	if m.kind=="tentacle":
		t.res[2]+=6
		t.gems+=1
		emit("gain",m.p-Vector2(0,60),1.5,"+6",2)
		if t.id==viewer:notice("击退触手 · 获得 6 矿石",viewer)
	if m.kind!="invasion":
		missile(t.id,"echo",m.p,CENTER,40 if m.kind=="tentacle" else 12,m.p.distance_to(CENTER)/800.0)
	emit("splash",m.p,0.65)

func _dent(t:Dictionary,b:Dictionary,dmg:int):
	if b.hp<=0:return
	b.hp-=dmg
	b.last_hit=elapsed
	emit("hit",b.p-Vector2(0,40),0.3)
	if b.hp>0:return
	if b.kind=="hall":
		b.hp=1
		return
	b.hp=0
	if b.build>=1:t.count[b.kind]=maxi(0,count(t,b.kind)-1)
	if b.kind in R.ALL_LANDMARK_KEYS:
		var landmark_state=t.landmarks.get(b.kind,{})
		if str(landmark_state.get("state",""))=="constructing":
			t.landmark_build=null
			t.landmark_choice.erase(str(Content.get_landmark_def(b.kind).age))
			t.landmarks.erase(b.kind)
	if t.cast!=null and t.cast.origin.id==b.id:_interrupt(t)
	t.buildings.erase(b)
	lookup.erase(b.id)
	var sz=R.area(b.kind)
	for x in sz.x:
		for y in sz.y:
			var q=b.tile+Vector2i(x,y)
			t.occupied.erase(q)
			if meadow:
				field.set_solid(absolute(t.id,q),false)
				occupied_all.erase(absolute(t.id,q))
	for u in t.people:
		if u.kind=="worker" and u.site!=null and u.site.has("id") and u.site.id==b.id and not u.locked:
			if u.cargo<0:u.task="idle"
	emit("burst",b.p,0.8)
	if t.id==viewer:
		audio("crash")
		notice(R.NAME[b.kind]+"被摧毁 · 可重建",1)
	rebuild_paths(t)

func _spawn(t:Dictionary,k:String,p:Vector2,warn:float,attacker:=-1):
	var hp=int((75+phase*19)*(2.1 if k=="tentacle" else (1.2 if k=="invasion" else 1.0)))
	var m={"kind":k,"id":_new_id(),"p":p,"spawn":p,"max":hp,"hp":hp,"target":t.id,"team":attacker,
		"warn":warn,"duration":warn,"hit":0.35,"flash":0.0,"age":0.0,"strike":0.0,"victim":null,"home":t.base}
	monsters.append(m)
	lookup[m.id]=m
	t.threats.append(m)

func _waves(dt:float):
	if mode==1 and elapsed<300.0:
		# Keep the beast visually present, but defer its hostile production until
		# the long-match development window has elapsed.
		return
	if elapsed>=next_wave:
		wave_index+=1
		next_wave=elapsed+[37,29,22,18][phase]
		for t in teams:
			var dir:Vector2=(t.base-CENTER).normalized()
			var count_m=2+(1 if phase>=1 else 0)+(1 if phase>=3 else 0)
			# The central beast is the only monster source. On the grassland map
			# Every wave starts on the ring around the central beast. The warning and
			# the actual threat therefore share a readable origin.
			var ring=[680.0,560.0,430.0,300.0][phase]
			for i in count_m:
				var spread=(i-(count_m-1)*0.5)*68
				var p=CENTER+dir*ring+dir.orthogonal()*spread
				_spawn(t,"slime" if i==0 or phase==0 else "eye",p,1.6+0.25*i)
		notice("第 %d 波海潮 · 守住领地"%wave_index,1)
		audio("alarm")
	if elapsed>=next_arm:
		next_arm=elapsed+[50,36,26,19][phase]
		for t in teams:
			var aim=first(t,"hall")
			if phase>1 and t.buildings.size()>2 and rng.randf()<0.54:
				aim=t.buildings[rng.randi_range(1,t.buildings.size()-1)]
			var toward=(t.base-CENTER).normalized()
			var tentacle_pos=CENTER+toward*([620.0,510.0,390.0,260.0][phase])+toward.orthogonal()*rng.randf_range(-54.0,54.0)
			_spawn(t,"tentacle",tentacle_pos,2.8)
		notice("潮渊触手即将破水",3)
	if phase>=1 and elapsed>next_weather:
		next_weather=elapsed+34.0
		storm_time=12
		storm=Vector2.from_angle(rng.randf()*TAU)*300
	storm_time=maxf(0,storm_time-dt)
	for m in monsters.duplicate():
		var t=teams[m.target]
		m.age+=dt
		m.flash-=dt
		if m.warn>0:
			m.warn-=dt
			continue
		m.hit-=dt
		m.strike-=dt
		var b=_closest(t,t.buildings,m.p)
		if b==null:continue
		var dist=m.p.distance_to(b.p)
		var tent=m.kind=="tentacle"
		var aim=b
		if not tent:
			for u in t.people:
				if u.away or u.hp<=0 or u.kind not in R.TROOPS:continue
				var near=m.p.distance_to(u.p)
				if near<dist and near<=90:
					aim=u
					dist=near
			if dist>46:
				m.p=m.p.move_toward(aim.p,dt*(54+phase*9))
				continue
		if m.hit<=0:
			m.hit=1.8 if tent else 1.5
			m.strike=0.55
			var damage=roundi((12+phase*2)*(1.55 if tent else 1.0)*(1.20 if night() else 1.0))
			if aim.has("tile"):_dent(t,aim,damage)
			else:
				troops.hit(self,aim,damage,m.team)
		if m.age>24 or (tent and m.age>13):
			t.threats.erase(m)
			monsters.erase(m)
			lookup.erase(m.id)
			m.hp=0
			emit("splash",m.p)

func night()->bool:
	return fmod(elapsed,125.0)>89.0

func boss_shore(p:Vector2)->bool:
	# The central lake is a hard range gate. Only units that have reached the
	# shoreline band can fire at the central beast on the grass map.
	if not meadow:return true
	var d=p.distance_to(CENTER)
	return d>=420.0 and d<=1050.0


func _structures(t:Dictionary,dt:float):
	if t.race==1:
		var living=0
		for b in t.buildings:
			if b.kind in ["wood","farm","school"] and b.build>=1:living+=1
		t.res[1]+=dt*0.32*living
		t.res[3]+=dt*0.18*maxi(1,living)
	if t.race==3:
		t.res[3]=0
	for b in t.buildings:
		if b.build<1:continue
		if b.kind=="farm":b.field=fmod(b.field+dt/11.0,1.0)
		if b.kind in ["guard","bolt"]:
			b.charge-=dt
			if b.charge>0:continue
			# Fortresses and inland guard structures defend units and buildings.
			# Only shore bolt towers and soldiers are allowed to damage the central
			# beast. The fort objective itself never fires at the beast.
			var m=troops.enemy(t,b.p,335+count(t,"beacon")*90,meadow,false)
			if m:
				b.charge=1.24
				missile(t.id,"bow",b.p-Vector2(0,122),m.p,26,0.25,m)
			elif b.kind=="bolt":
				b.charge=5.3
				# Shore bolt towers provide the explicit anti-boss defense. The hall
				# remains passive, while towers keep the match finishable.
				missile(t.id,"auto",b.p-Vector2(0,120),CENTER,45,_flight(b.p))
		if b.kind=="hall" and b.hp<90 and turn%20==0:b.hp+=1
	t.arrows-=dt
	# The town hall is an economic headquarters. It no longer fires global
	# volleys at the central beast. Damage must come from units, towers,
	# or explicitly cast abilities.
	var cast=t.cast
	if cast!=null:
		cast.time-=dt
		if cast.time<=0.0001:
			var p:Vector2=cast.origin.p-Vector2(0,124) if cast.kind=="thunder" else Vector2(-242,-418)
			missile(t.id,cast.kind,p,CENTER,cast.power,cast.travel)
			t.cast=null


func _ai_build(t:Dictionary,k:String)->bool:
	if can(t,k)!="":return false
	var chosen=Vector2i(100,100)
	var choices=[]
	for xx in range(-7,9):
		for yy in range(-5,5):
			var c=R.adapt(t.id,Vector2i(xx,yy),R.area(k))
			var p=spot(t.id,c,R.area(k))
			var rank=p.length() if k in ["bolt","guard"] else p.distance_to(t.base)
			if check_site(t,k,c,false)!="":continue
			choices.append([rank+rng.randf_range(-10,35),c])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	for opt in choices.slice(0,8):
		chosen=opt[1]
		if build(t,k,chosen)=="":return true
	return false

func _ai(t:Dictionary,dt:float):
	t.ai_timer-=dt
	if t.ai_timer>0:return
	var idx:int=t.id
	t.ai_timer=rng.randf_range(2.6,5.6) if phase<3 else rng.randf_range(0.5,1.35)
	var goal=["bolt","guard","market","school","wood","mine","house","beacon","bolt","guard"]
	# Land-only phase. Sea logistics are intentionally unavailable.
	if count(t,"camp")==0:goal.push_front("camp")
	if count(t,"farm")==0:goal.push_front("farm")
	var j:int=0
	var total={}
	for b in t.buildings:total[b.kind]=total.get(b.kind,0)+1
	if (phase<3 or mode==1) and t.villagers>=3:
		for k in goal:
			j+=1
			var wanted=2 if j>goal.size()-2 else 1
			if total.get(k,0)>=wanted:continue
			if _ai_build(t,k):break
	if t.army<(10 if meadow else 5) and t.villagers>3 and (phase<3 or mode==1):
		var type="bow" if idx==2 else ("raider" if idx==1 else "mage")
		if command(t,type)!="":command(t,"sword")
	if elapsed>48 and phase<3:
		if t.race==0:
			if t.age<2 and t.landmark_build==null:command(t,"human_ironworks" if idx%2==0 else "human_knight_order")
			elif t.age<3 and t.landmark_build==null:command(t,"human_royal_court" if idx%2==0 else "human_cathedral")
			var human_branch=["human_engineering","human_military_discipline","human_royalty"][idx%3]
			if t.tech.get(human_branch,0)<3:command(t,human_branch)
		else:
			var race_landmarks:Array=R.RACE_LANDMARK_KEYS[t.race]
			if t.level<2 and t.landmark_build==null:command(t,race_landmarks[idx%2])
			elif t.level<3 and t.landmark_build==null:command(t,race_landmarks[2+idx%2])
			var branch=["wealth","navy","wealth","arcana"][idx]
			if t.tech[branch]<3:command(t,branch)
			elif t.level<3:command(t,"crown")
			elif t.tech.arcana<3:command(t,"arcana")
	if t.cast==null:
		var confidence=0.7 if phase==3 else 0.48
		if mode==2 and elapsed<2+t.id:return
		if rng.randf()<confidence or boss<300:
			var spell="meteor" if (rng.randf()<0.45 or idx==3) else "thunder"
			if command(t,spell)!="":command(t,"meteor" if spell=="thunder" else "thunder")

func _kingdom(t:Dictionary,dt:float):
	_auto_workers(t,dt)
	_advance_landmark(t,dt)
	_age_corpses(t,dt)
	for mist in t.mist_fields.duplicate():
		mist.remain-=dt
		mist.cool=maxf(0.0,mist.get("cool",0.0)-dt)
		if mist.remain<=0:t.mist_fields.erase(mist)
	for b in t.buildings:
		if b.kind!="wall" or not b.get("gate",false) or not b.get("auto_gate",false):continue
		if b.get("open",false) and b.get("passage_until",0.0)>0.0 and elapsed>=b.passage_until:
			var occupied=false
			for u in t.people:
				# Resource workers can pause beside a gate while harvesting. They do
				# not represent a passage in progress, so only builders and moving
				# units keep an automatic gate open.
				if u.kind=="worker" and u.task not in ["build","mend"]:continue
				if not u.away and u.p.distance_to(b.p)<78.0:
					occupied=true
					break
			if occupied:
				b.passage_until=elapsed+0.75
			else:
				b.open=false
				b.passage_until=0.0
				field.set_solid(absolute(t.id,b.tile),true)
				rebuild_paths(t)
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
	troops.maintain(self,t,dt)
	for u in t.people.duplicate():
		if u.away:continue
		u.anim_time+=dt
		u.hold-=dt
		u.next-=dt
		u.cool-=dt
		u.hurt-=dt
		if u.kind=="lord":_lord(t,u,dt)
		elif u.kind=="worker":_worker(t,u,dt)
		else:troops.move(self,t,u,dt)
	if not is_player(t.id):
		_ai(t,dt)
		if meadow:troops.plan(self,t,dt)

func _auto_workers(t:Dictionary,dt:float):
	if t.race not in [0,2,3]:return
	if not t.get("worker_auto",true):
		t.worker_pause="自动招募已关闭"
		return
	t.worker_ring_angle=fmod(t.worker_ring_angle+dt*TAU/8.0,TAU)
	t.worker_ring_flash=maxf(0.0,t.worker_ring_flash-dt)
	t.worker_timer-=dt
	t.worker_ring=clampf(1.0-t.worker_timer/8.0,0.0,1.0)
	if t.worker_timer>0:
		t.worker_pause=""
		return
	if t.res[3]<2 or not has_room(t):
		t.worker_timer=0.0
		t.worker_ring=1.0
		t.worker_pause="需要 2 粮食" if t.res[3]<2 else "人口已满"
		return
	var hall=first(t,"hall")
	if hall==null:
		t.worker_pause="等待主城"
		return
	t.worker_pause=""
	t.res[3]-=2
	var v=unit(t,"worker",hall.p+Vector2(rng.randf_range(-28,28),rng.randf_range(25,48)))
	v.labor=_pick_work(t,v)
	_find_job(t,v)
	t.worker_ring=0.0
	t.worker_ring_flash=0.65
	t.worker_timer=8.0
	if t.id==viewer:notice(("农民" if t.race==0 else "牧兽工")+"自动加入队列",t.id)

func _special_buildings(t:Dictionary,dt:float):
	# A tree seedling has three stages. Progress remains visible to the
	# renderer and a destroyed seedling is removed without refunding resources.
	for item in t.tree_queue.duplicate():
		var b=item.get("b",null)
		if b==null or b.get("hp",0)<=0:
			t.tree_queue.erase(item)
			continue
		item.remain-=dt
		var progress=clampf(1.0-item.remain/12.0,0.0,1.0)
		item.stage=1 if progress<0.34 else (2 if progress<0.72 else 3)
		b.tree_stage=item.stage
		b.build=progress
		b.hp=maxi(1,roundi(b.max*maxf(0.25,progress)))
		if item.remain>0:continue
		b.build=1.0
		b.hp=b.max
		t.count[b.kind]=t.count.get(b.kind,0)+1
		t.tree_queue.erase(item)
		emit("ring",b.p,0.9,"",t.id)
		if t.id==viewer:notice("树苗已成长为 "+R.NAME.get(b.kind,b.kind),t.id)
	# Undead channels can be interrupted by destroying the foundation. The
	# unfinished building stays in place until the channel ends.
	for item in t.underground_queue.duplicate():
		var b=item.get("b",null)
		if b==null or b.get("hp",0)<=0:
			t.underground_queue.erase(item)
			continue
		item.remain-=dt
		b.build=clampf(1.0-item.remain/9.0,0.0,1.0)
		b.hp=maxi(1,roundi(b.max*maxf(0.25,b.build)))
		if item.remain>0:continue
		b.build=1.0
		b.hp=b.max
		t.count[b.kind]=t.count.get(b.kind,0)+1
		t.underground_queue.erase(item)
		emit("ring",b.p,0.9,"",t.id)
		if t.id==viewer:notice("地下召唤完成 · "+R.NAME.get(b.kind,b.kind),t.id)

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
	troops.objectives(self,R.STEP)
	troops.riptide(self)
	if turn%2==0:troops.space_out(self)
	if turn%6==1:field.reveal(teams[viewer],night(),turn)
	_waves(R.STEP)
	if turn%4==1:troops.refresh_buckets(self)
	for t in teams:_kingdom(t,R.STEP)
	_projectiles(R.STEP)

# Commands contain only an action name and two integers. Local and LAN games
# use this same validation and resolution path.
func is_player(i:int)->bool:
	return (humans & (1<<i))!=0

func apply_order(slot:int,k:String,x:int=0,y:int=0)->String:
	if not is_player(slot) or winner>=0:return ""
	var t=teams[slot]
	if k.begins_with("wall~"):
		var bits=k.split("~")
		if bits.size()!=5 or not bits[1].is_valid_int() or not bits[2].is_valid_int() or not bits[3].is_valid_int() or not bits[4].is_valid_int():return "无效城墙指令"
		return build_wall(t,_wall_tiles(Vector2i(int(bits[1]),int(bits[2])),Vector2i(int(bits[3]),int(bits[4]))))
	if k.contains("~"):return troops.receive(self,t,k,x,y)
	match k:
		"move":
			riding[slot]=Vector2(clampi(x,-1,1),clampi(y,-1,1))
			return ""
		"go":
			if not direct(t,Vector2(x,y)):return "领主可在自己的岛上骑行"
			return ""
		"party":
			t.party=clampi(t.party+clampi(x,-1,1),1,5)
			return ""
		"rally":return command(t,k,Vector2(x,y))
		"recruit":
			if x==0:return command(t,k)
			for w in t.wanderers:
				if w.id==x:return command(t,k,w)
			return "这位流民已经加入"
		"cancel_train":return cancel_training(t,x)
		_:
			if k in R.DECK[0] or k in R.DECK[1] or k=="outpost":return build(t,k,Vector2i(x,y))
			if k in R.ALL_LANDMARK_KEYS:return command(t,k,Vector2i(x,y))
			# Unit cards use their immutable ContentRegistry IDs. Keep the legacy
			# mechanic keys below for old saves and hotkeys, while accepting every
			# faction's eight content IDs through the same production path.
			if Content.get_unit_def(k)!=null or k in R.COMMAND or k in R.ALL_LANDMARK_KEYS or k in R.DECK[2] or k in R.HUMAN_V2_KEYS or k in R.DECK[3] or k in ["human_engineering","human_military_discipline","human_royalty","final_verdict"]:return command(t,k)
	return "无效指令"

func network_step(mask:int,orders:Array):
	if humans!=mask:
		for i in 4:
			if is_player(i) and not mask&(1<<i):
				riding[i]=Vector2.ZERO
				notice(R.LORDS[i]+"离开，电脑接管",i)
		humans=mask
	for item in orders:
		var reason=apply_order(item[0],item[1],item[2],item[3])
		if reason!="" and item[0]==viewer:complaints.append(reason)
	step()

func fingerprint()->int:
	var values=[turn,boss,phase,winner,rng.state,monsters.size(),shots.size(),serial]
	for s in posts:values.append_array([s.team,int(s.progress*100),s.contender,s.get("guards_left",0),int(s.get("cleanup",0.0)*10)])
	for t in teams:
		for u in t.people:
			if u.kind!="worker":values.append_array([u.id,u.cmd,u.hp,u.p.round()])
		values.append_array([t.score,t.race,t.hero_xp,t.hero_level,t.army,t.villagers,t.res,t.level,t.age,t.landmark_choice,t.landmarks,t.items,t.buildings.size(),t.lord.p.round(),t.party,t.train_queue.size(),t.tree_queue.size(),t.underground_queue.size(),t.corpses.size(),t.mist_fields.size(),t.upkeep_remainder,t.worker_auto,t.labor_focus,t.research,t.research_queue,t.tech,t.cast.get("kind","") if t.cast!=null else ""])
	return hash(values)
