@tool
class_name CombatSystem
extends "res://game/domain/systems/match_system.gd"

var buckets={}

func revive_time(t:Model.Team)->float:
	return 20.0+8.0*maxi(0,t.hero_level-1)

func make_corpse(v:Model.Vital,owner_team:int=-1):
	var state=_owner.get_ref()
	# Corpses are passive timed records. They cannot be selected, moved or
	# destroyed by another player, and their value expires naturally.
	var victim_team=int(v.team)
	var owner=owner_team if owner_team>=0 and owner_team<state.teams.size() else victim_team
	if owner<0 or owner>=state.teams.size():owner=state.viewer
	if owner<0 or owner>=state.teams.size():return
	var death=null
	if (v is Model.Unit):
		var kind=str(v.kind)
		death=Model.Death.new()
		death.race=int(v.race)
		death.team=victim_team
		death.source=("pawn" if kind=="worker" else R.PERSON.get(kind,"warrior"))
		death.face=int(v.face)
	var corpse:=Model.Corpse.new()
	corpse.id=state.new_id()
	corpse.p=v.p
	corpse.kind=v.kind
	corpse.age=0.0
	corpse.life=24.0
	corpse.death=death
	state.teams[owner].corpses.append(corpse)

func age_corpses(t:Model.Team,dt:float):
	for corpse in t.corpses.duplicate():
		corpse.age+=dt
		if corpse.age>=corpse.life:t.corpses.erase(corpse)

func unit_stats(u:Model.Unit)->Array:
	if u.kind=="lord":return Content.groups.heroes[u.race].stats
	var definition=Content.get_unit_def(str(u.content_id))
	if definition!=null:return definition.combat_stats()
	return R.SOLDIER.get(str(u.kind),R.SOLDIER["sword"]).duplicate()

func missile(i:int,k:String,origin:Vector2,hit:Vector2,dmg:int,duration:float,enemy=null):
	var state=_owner.get_ref()
	var flight=ceili(duration/R.STEP)
	var shot:=Model.Projectile.new()
	shot.kind=k
	shot.team=i
	shot.start=origin
	shot.p=origin
	shot.end=hit
	shot.pow=dmg
	shot.duration=flight*R.STEP
	shot.eta=(state.turn+flight)*R.STEP
	shot.born=state.turn
	shot.due=state.turn+flight
	shot.age=0.0
	shot.enemy=enemy
	shot.id=state.new_id()
	state.shots.append(shot)

func rank(a:Model.Projectile,b:Model.Projectile)->bool:
	var state=_owner.get_ref()
	if a.due!=b.due:return a.due<b.due
	if a.team!=b.team:return state.priority[a.team]<state.priority[b.team]
	return a.id<b.id

func projectiles(dt:float):
	var state=_owner.get_ref()
	var due=[]
	for s in state.shots:
		s.age=(state.turn-s.born)*R.STEP
		var f=clampf(s.age/s.duration,0,1)
		if s.enemy!=null:s.end=s.enemy.p-Vector2(0,24)
		s.p=s.start.lerp(s.end,f)
		if s.kind in ["arrow","bow"]:s.p.y-=sin(f*PI)*(57 if s.enemy==null else 20)
		if state.turn>=s.due:due.append(s)
	if due.is_empty():return
	due.sort_custom(rank)
	for s in due:
		state.shots.erase(s)
		if s.enemy!=null:
			if s.enemy.hp>0:hit(s.enemy,s.pow,s.team)
		elif state.winner<0:
			hurt_boss(s)

func hurt_boss(s:Model.Projectile):
	var state=_owner.get_ref()
	var t=state.teams[s.team]
	var dmg=mini(state.boss,s.pow)
	if s.kind=="verdict":
		# The final spell has a deterministic execution line and a fixed
		# percentage hit outside that line.
		dmg=state.boss if state.boss*100<=state.full*12 else mini(state.boss,roundi(state.full*0.08))
	state.boss-=dmg
	t.score+=dmg
	t.best=maxi(t.best,dmg)
	t.income+=dmg*0.026
	t.mana=minf(100.0,t.mana+dmg*0.045)
	if t.income>=1:
		t.res[0]+=int(t.income)
		t.income-=int(t.income)
	state.red_flash=0.12
	var big=s.kind in ["meteor","thunder","verdict"]
	if big:
		state.shake=0.34
		state.audio("blast" if s.kind in ["meteor","verdict"] else "spark")
	state.emit("burst" if s.kind in ["meteor","verdict"] else "bolt",s.end,0.52,"",s.team)
	state.emit("damage" if not big else "crit",s.end+Vector2((s.team%2*2-1)*35,-50+28*int(s.team/2)),0.94,str(dmg),s.team)
	var entry:=Model.Event.new()
	entry.when=state.elapsed
	entry.kind=s.kind
	entry.team=s.team
	entry.amount=dmg
	entry.hp=state.boss
	state.logbook.push_front(entry)
	if state.logbook.size()>12:state.logbook.pop_back()
	var ratio=float(state.boss)/state.full
	var next=3 if ratio<=0.1 else (2 if ratio<=0.3 else (1 if ratio<=0.7 else 0))
	if next>state.phase:
		state.phase=next
		state.enrage_until=state.elapsed+2.5
		state.audio("alarm")
		state.notice("巨兽进入"+R.PHASE[state.phase]+"阶段")
		state.next_wave=minf(state.next_wave,state.elapsed+7)
	if state.boss<=0:
		state.winner=s.team
		state.lethal=s.kind
		state.audio("win" if state.winner==state.viewer else "loss")
		state.shake=0.65

func damage_monster(m:Model.Monster,dmg:int,team:int):
	var state=_owner.get_ref()
	if m.hp<=0:return
	m.hp-=dmg
	m.flash=0.12
	state.emit("hit",m.p-Vector2(0,24),0.27,"",team)
	if m.hp>0:return
	var t=state.teams[m.target]
	make_corpse(m,team)
	state.monsters.erase(m)
	state.lookup.erase(m.id)
	t.threats.erase(m)
	t.kills+=1
	t.res[0]+=4 if m.kind=="tentacle" else 2
	if team>=0 and state.teams[team].race==3:state.teams[team].soul+=2 if m.kind=="tentacle" else 1
	t.mana=minf(100.0,t.mana+4)
	if m.kind=="tentacle":
		t.res[2]+=6
		t.gems+=1
		state.emit("gain",m.p-Vector2(0,60),1.5,"+6",2)
		if t.id==state.viewer:state.notice("击退触手 · 获得 6 矿石",state.viewer)
	if m.kind!="invasion":
		missile(t.id,"echo",m.p,CENTER,40 if m.kind=="tentacle" else 12,m.p.distance_to(CENTER)/800.0)
	state.emit("splash",m.p,0.65)

func damage_building(t:Model.Team,b:Model.Building,dmg:int):
	var state=_owner.get_ref()
	if b.hp<=0:return
	b.hp-=dmg
	b.last_hit=state.elapsed
	state.emit("hit",b.p-Vector2(0,40),0.3)
	if b.hp>0:return
	if b.kind=="hall":
		b.hp=1
		return
	b.hp=0
	if b.build>=1:t.count[b.kind]=maxi(0,state.economy.count(t,b.kind)-1)
	if Content.get_landmark_def(b.kind)!=null:
		if t.landmark_status(b.kind)=="constructing":
			t.landmark_build=null
			t.landmark_choice.erase(str(Content.get_landmark_def(b.kind).age))
			t.landmarks.erase(b.kind)
	if t.cast!=null and t.cast.origin.id==b.id:state.ability.interrupt(t)
	t.buildings.erase(b)
	state.lookup.erase(b.id)
	var sz=R.area(b.kind)
	for x in sz.x:
		for y in sz.y:
			var q=b.tile+Vector2i(x,y)
			t.occupied.erase(q)
			if state.meadow:
				state.field.paths.set_solid(state.absolute(t.id,q),false)
				state.occupied_all.erase(state.absolute(t.id,q))
	for u in t.people:
		if u.kind=="worker" and u.site!=null and u.site.id==b.id and not u.locked:
			if u.cargo<0:u.task="idle"
	state.emit("burst",b.p,0.8)
	if t.id==state.viewer:
		state.audio("crash")
		state.notice(R.NAME[b.kind]+"被摧毁 · 可重建",1)
	state.movement.rebuild_paths(t)

func boss_shore(p:Vector2)->bool:
	var state=_owner.get_ref()
	# The central lake is a hard range gate. Only units that have reached the
	# shoreline band can fire at the central beast on the grass map.
	if not state.meadow:return true
	var d=p.distance_to(CENTER)
	return d>=420.0 and d<=1050.0

func structures(t:Model.Team,dt:float):
	var state=_owner.get_ref()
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
			var m=enemy(t,b.p,335+state.economy.count(t,"beacon")*90,state.meadow,false)
			if m:
				b.charge=1.24
				missile(t.id,"bow",b.p-Vector2(0,122),m.p,26,0.25,m)
			elif b.kind=="bolt":
				b.charge=5.3
				# Shore bolt towers provide the explicit anti-boss defense. The hall
				# remains passive, while towers keep the match finishable.
				missile(t.id,"auto",b.p-Vector2(0,120),CENTER,45,state.ability.flight_time(b.p))
		if b.kind=="hall" and b.hp<90 and state.turn%20==0:b.hp+=1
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

func init_unit(u:Model.Unit):
	u.cmd="idle"
	u.mark=0
	u.anchor=u.p
	u.slot=Vector2.ZERO
	u.foe=0
	u.stance=1
	u.revive=0.0
	u.scan=0.0
	u.follow_speed=0.0
	u.dust=0.0
	u.gate=0.0
	if u.kind=="lord":
		u.max=Content.groups.heroes[u.race].stats[0]
		u.hp=u.max

func troops_of(t:Model.Team,with_lord:=false)->Array:
	var arr=[]
	for u in t.people:
		if can_select(u) and (with_lord or u.kind!="lord"):arr.append(u)
	return arr

func can_select(u:Model.Unit)->bool:
	return not u.away and u.hp>0 and (u.kind in R.TROOPS or u.kind=="lord")

func refresh_buckets():
	var g=_owner.get_ref()
	buckets.clear()
	for t in g.teams:
		for u in t.people:
			if can_select(u):_register(u)
		for b in t.buildings:_register(b)
	for m in g.monsters:
		if m.warn<=0:_register(m)

func _register(obj:Model.Vital):
	var key=Vector2i((obj.p/448).floor())
	if not buckets.has(key):buckets[key]=[]
	buckets[key].append(obj)

func enemy(t:Model.Team,p:Vector2,r:float,other:bool,buildings:=true):
	var best=null
	var low=INF
	var key=Vector2i((p/448).floor())
	var rings=ceili(r/448)
	for x in range(-rings,rings+1):
		for y in range(-rings,rings+1):
			var nearby=buckets.get(key+Vector2i(x,y))
			if nearby==null:continue
			for v in nearby:
				if v.hp<=0 or v.team==t.id:continue
				if (v is Model.Monster and v.guardian):
					# Neutral point guardians are persistent combat units. They are
					# valid targets on the meadow map and do not use warning timers.
					if not other:continue
				elif (v is Model.Monster):
					if v.target!=t.id or v.warn>0:continue
				elif not other or v.away:continue
				if (v is Model.Building) and (not buildings or (v.kind=="hall" and v.hp==1)):continue
				var d=p.distance_squared_to(v.p)
				if d>r*r:continue
				# When a player enemy is also in range, defensive emplacements
				# prioritize the invading army. Guardians remain valid fallback
				# targets once no hostile player unit is nearby.
				if (v is Model.Monster and v.guardian):d+=70000
				if (v is Model.Building):d+=65000
				if d<low:
					low=d
					best=v
	return best

func hit(v:Model.Vital,amount:int,source:int):
	var g=_owner.get_ref()
	if v.hp<=0:return
	if v.team>=0 and v.kind=="lord" and g.teams[v.team].hero_shield>0.0:
		amount=roundi(amount*0.55)
	if (v is Model.Monster and v.guardian):
		g.objective.guardian_struck(v,amount,source)
		return
	if (v is Model.Monster):
		damage_monster(v,amount,source)
		return
	if v.away:return
	var t=g.teams[v.team]
	if (v is Model.Building):
		damage_building(t,v,amount)
		return
	v.hp-=amount
	v.hurt=0.14
	g.emit("hit",v.p-Vector2(0,25),0.27,"",source)
	if v.hp>0:return
	g.emit("dust",v.p)
	v.hp=0
	if v.kind=="lord":
		v.away=true
		v.revive=revive_time(t)
		v.path.clear()
		v.cmd="idle"
		v.foe=0
		if t.recruit!=null:
			t.res[0]+=6
			t.recruit=null
		if v.team==g.viewer:g.notice("领主负伤 · %.0f 秒后在主城返回"%v.revive,t.id)
	else:
		if v.kind!="worker":t.army-=1
		make_corpse(v,v.team)
		t.people.erase(v)
		g.lookup.erase(v.id)
		g.movement.assign_formation(t)
	if source>=0 and source!=t.id:
		g.teams[source].res[0]+=2
		if g.teams[source].race==3:g.teams[source].soul+=1
		g.ability.hero_xp(g.teams[source],8)

func strike(t,u,v,stats):
	var g=_owner.get_ref()
	if u.cool>0:
		g.movement.pose(u,"idle")
		return
	var lord=t.lord
	var aura_radius=190.0+(30.0 if "royal_banner" in t.items else 0.0)
	var aura=1.25 if u.kind!="lord" and not lord.away and u.p.distance_to(lord.p)<aura_radius else 1.0
	var hero_bonus=1.0
	if t.hero_boost>0.0 and u.kind!="lord":hero_bonus=1.22
	var counter_bonus:=0
	var definition=Content.get_unit_def(str(u.content_id))
	if definition!=null and v!=null:
		var defenses=v.defense_tags if v is Model.Unit else []
		if (v is Model.Building):defenses=["建筑"]
		elif (v is Model.Monster):defenses=["巨兽"] if v.kind in ["kraken","tentacle"] else ["轻型"]
		for defense in defenses:counter_bonus+=int(definition.counter_damage.get(defense,0))
	var tag_mult=1.0 if definition!=null else _tag_multiplier(u,v)
	var military_bonus:float=1.0+float(t.tech.navy)*0.2 if t.race!=0 else 1.0
	var damage=roundi((stats[1]+counter_bonus)*u.damage_scale*aura*hero_bonus*military_bonus*tag_mult)
	u.cool=stats[3]
	u.hold=0.43
	g.movement.pose(u,"attack")
	if v==null:
		if g.meadow and not boss_shore(u.p):
			# Moving toward the assigned boss shoreline is handled by move().
			return
		# Tentacle hits and aimed volleys transfer a fraction of unit damage through the shell.
		u.cool=stats[3]+1.75
		var dist=u.p.distance_to(Vector2.ZERO)
		var shot=roundi(damage*0.27)
		if u.kind in ["sword","spear","raider","lord"]:
			var limb=u.p.normalized()*minf(u.p.length()-26,528)
			g.emit("limb",limb,0.84,"",t.id)
			missile(t.id,u.kind,limb,g.CENTER,shot,maxf(0.35,dist/850.0))
		else:missile(t.id,u.kind,u.p-Vector2(0,30),g.CENTER,shot,maxf(0.34,dist/680.0))
	elif u.kind in ["bow","monk","mage"]:
		missile(t.id,u.kind,u.p-Vector2(0,34),v.p,damage,0.29,v)
	else:hit(v,damage,t.id)
	if u.kind=="monk":
		for other in t.people:
			if can_select(other) and other.hp<other.max and u.p.distance_to(other.p)<216:
				other.hp=mini(other.max,other.hp+13)
				g.emit("heal",other.p,0.55)
				break

func _tag_multiplier(u:Model.Unit,v):
	if v==null:return 1.0
	var defense=v.defense_tags if v is Model.Unit else []
	if (v is Model.Building):
		defense=["建筑"]
	elif (v is Model.Monster):
		defense=["巨兽"] if v.kind in ["kraken","tentacle"] else ["轻型"]
	for attack in u.attack_tags:
		for target in defense:
			if attack=="反"+target:return 1.35
	return 1.0

func maintain(t:Model.Team,dt:float):
	var g=_owner.get_ref()
	var l=t.lord
	if l.revive>0:
		l.revive-=dt
		if l.revive<=0:
			l.hp=l.max
			l.away=false
			l.p=g.spot(t.id,g.movement.near_tile(t,Vector2i.ZERO))
			l.anchor=l.p
			l.walk=false
			g.emit("ring",l.p,0.64,"",t.id)
			if t.id==g.viewer:g.notice("领主已重回战场",t.id)
	if g.turn%40==0:
		for b in t.buildings:
			if b.kind!="outpost" or b.build<1:continue
			for u in t.people:
				if can_select(u) and u.hp<u.max and u.p.distance_to(b.p)<320:
					u.hp=mini(u.max,u.hp+6)
					g.emit("heal",u.p,0.6)
