@tool
class_name ObjectiveSystem
extends "res://game/domain/systems/match_system.gd"
const Valley=preload("res://game/domain/world/terrain_map.gd")
func spawn_guardians():
	var state=_owner.get_ref()
	# Neutral camps use real combat entities. They stay bound to the point,
	# patrol inside its radius and become normal targets for player attacks.
	for s in state.posts:
		var total:int=s.guards_left
		if total<=0:continue
		var hp_each:int=64+int(s.guard_level)*14
		s.guard_hp=total*hp_each
		for i in total:
			var angle=TAU*float(i)/maxi(1,total)
			var p=s.p+Vector2.from_angle(angle)*(42.0+12.0*(i%2))
			var m:=Model.Monster.new()
			m.kind="guardian"
			m.guardian=true
			m.guardian_type=i%3
			m.post_id=s.id
			m.id=state.new_id()
			m.p=p
			m.spawn=p
			m.home=s.p
			m.max=hp_each
			m.hp=hp_each
			m.team=-1
			m.target=-1
			m.warn=0.0
			m.duration=0.0
			m.hit=0.0
			m.flash=0.0
			m.age=0.0
			m.strike=0.0
			m.victim=null
			state.monsters.append(m)
			state.lookup[m.id]=m

func guardian_struck(m:Model.Monster,dmg:int,team:int):
	var state=_owner.get_ref()
	if m==null or m.hp<=0:return
	m.hp-=dmg
	m.flash=0.12
	state.emit("hit",m.p-Vector2(0,24),0.27,"",team)
	if m.hp>0:return
	var post=state.lookup.get(m.post_id)
	state.combat.make_corpse(m,team)
	state.monsters.erase(m)
	state.lookup.erase(m.id)
	if post!=null:
		post.guards_left=maxi(0,int(post.guards_left)-1)
		post.guard_hp=maxi(0,int(post.guard_hp)-m.max)
		if post.guards_left==0 and post.team<0:
			post.cleanup=5.0
			post.contender=-1
			post.progress=0.0
			state.notice("守护者已击败 · 清理营地 5 秒",state.viewer)
	if team>=0:
		state.teams[team].res[0]+=2
		state.ability.hero_xp(state.teams[team],4)
		if state.teams[team].race==3:state.teams[team].soul+=1
	state.emit("splash",m.p,0.65)

func grant_relic_item(t:Model.Team):
	var state=_owner.get_ref()
	if t.items.size()>=3:return
	for definition in Content.groups.items:
		var item_id=definition.id
		if item_id in t.items:continue
		t.items.append(item_id)
		if definition.stat=="building_health":
			for b in t.buildings:
				b.max=roundi(float(b.max)*definition.value)
				b.hp=b.max
		if t.id==state.viewer:state.notice("获得装备 · "+definition.name,t.id)
		return

func guardian_step(dt:float):
	var g=_owner.get_ref()
	# Guardians of one post search from the same point. Reuse the nearest
	# living target only within this phase. A lethal strike forces a rescan.
	var nearest={}
	for m in g.monsters.duplicate():
		if not m.guardian or m.hp<=0:continue
		m.age+=dt
		m.flash=maxf(0.0,m.flash-dt)
		m.hit=maxf(0.0,m.hit-dt)
		var post=g.lookup.get(m.post_id)
		if post==null or post.team>=0:continue
		var target=nearest.get(post.id)
		if not nearest.has(post.id) or (target!=null and not g.combat.can_select(target)):
			target=null
			var best=INF
			for t in g.teams:
				for u in t.people:
					var d=u.p.distance_squared_to(post.p)
					if d>Valley.RADIUS*Valley.RADIUS or d>=best:continue
					if not g.combat.can_select(u):continue
					best=d
					target=u
			nearest[post.id]=target
		if target!=null:
			var dist=m.p.distance_to(target.p)
			if dist>54.0:
				m.p=m.p.move_toward(target.p,dt*(58.0+post.guard_level*7.0))
				m.strike=0.0
			elif m.hit<=0.0:
				m.hit=1.15
				m.strike=0.48
				g.combat.hit(target,roundi(9.0+post.guard_level*3.0),-1)
			else:
				m.strike=0.0
			var home=post.p+Vector2.from_angle(float(m.id))*36.0
			if m.p.distance_to(home)>10.0:m.p=m.p.move_toward(home,dt*42.0)

func objectives(dt:float):
	var g=_owner.get_ref()
	guardian_step(dt)
	for s in g.posts:
		# Neutral guardians must be cleared before the capture clock starts.
		if s.team<0 and s.guards_left>0:
			continue
		if s.team<0 and s.cleanup>0.0:
			s.cleanup=maxf(0.0,s.cleanup-dt)
			continue
		var sides=[0,0,0,0]
		var active=0
		var one=-1
		for t in g.teams:
			for u in t.people:
				if u.p.distance_squared_to(s.p)>Valley.RADIUS*Valley.RADIUS:continue
				if u.kind not in R.TROOPS or not g.combat.can_select(u):continue
				if sides[t.id]==0:
					active+=1
					one=t.id
				sides[t.id]+=1
		s.contested=active>1
		s.units=sides[one] if active==1 else 0
		if active==1 and s.team!=one:
			if s.contender!=one:
				s.contender=one
				s.progress=0.0
			s.progress+=dt/(15.0/mini(3,s.units))
			if s.progress>=0.99999:
				var previous=s.team
				s.team=one
				s.progress=0
				s.contender=-1
				s.reward=0
				s.charge=0
				g.ability.hero_xp(g.teams[one],20)
				if s.kind=="relic":grant_relic_item(g.teams[one])
				g.emit("ring",s.p,1.2,"",one)
				if previous==g.viewer or one==g.viewer:
					g.audio("finish" if one==g.viewer else "alarm")
					g.notice(R.LORDS[one]+"占领了"+R.NAME[s.kind],one)
		elif active<=1:
			s.progress=maxf(0,s.progress-dt*0.10)
			if s.progress<=0:s.contender=-1
		if s.team<0 or s.contested:continue
		s.reward+=dt
		var t=g.teams[s.team]
		match s.kind:
			"gold":
				if s.reward>=6:
					s.reward=0
					t.res[0]+=5
					t.res[2]+=3
					g.emit("gain",s.p-Vector2(0,105),1.1,"+5",0)
			"relic":t.mana=minf(100.0,t.mana+dt)
			"merc":
				if s.reward>=42 and g.economy.has_room(t):
					s.reward=0
					var p=g.spot(t.id,g.movement.near_tile(t,g.cell(t.id,s.p+Vector2(0,102))))
					var v=g.spawn.unit(t,Content.unit_for(t.race,"raider").id,p)
					v.cmd="hold"
					g.emit("ring",p,1.0,"",s.team)
					if t.id==g.viewer:g.notice("雇佣兵已在营地报到",t.id)
			"fort":
				s.charge-=dt
				if s.charge<=0:
					s.charge=1.45
					var v=g.combat.enemy(t,s.p,378,true,false)
					if v!=null:g.combat.missile(t.id,"bow",s.p-Vector2(0,96),v.p,24,0.32,v)
