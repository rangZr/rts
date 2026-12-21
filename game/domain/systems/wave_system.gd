@tool
class_name WaveSystem
extends "res://game/domain/systems/match_system.gd"

var surge_at=440
var incoming=[]

func spawn(t:Model.Team,k:String,p:Vector2,warn:float,attacker:=-1):
	var state=_owner.get_ref()
	var hp=int((75+state.phase*19)*(2.1 if k=="tentacle" else (1.2 if k=="invasion" else 1.0)))
	var m:=Model.Monster.new()
	m.kind=k
	m.id=state.new_id()
	m.p=p
	m.spawn=p
	m.max=hp
	m.hp=hp
	m.target=t.id
	m.team=attacker
	m.warn=warn
	m.duration=warn
	m.hit=0.35
	m.flash=0.0
	m.age=0.0
	m.strike=0.0
	m.victim=null
	m.home=t.base
	state.monsters.append(m)
	state.lookup[m.id]=m
	t.threats.append(m)

func waves(dt:float):
	var state=_owner.get_ref()
	if state.mode==1 and state.elapsed<300.0:
		# Keep the beast visually present, but defer its hostile production until
		# the long-match development window has elapsed.
		return
	if state.elapsed>=state.next_wave:
		state.wave_index+=1
		state.next_wave=state.elapsed+[37,29,22,18][state.phase]
		for t in state.teams:
			var dir:Vector2=(t.base-CENTER).normalized()
			var count_m=2+(1 if state.phase>=1 else 0)+(1 if state.phase>=3 else 0)
			# The central beast is the only monster source. On the grassland map
			# Every wave starts on the ring around the central beast. The warning and
			# the actual threat therefore share a readable origin.
			var ring=[680.0,560.0,430.0,300.0][state.phase]
			for i in count_m:
				var spread=(i-(count_m-1)*0.5)*68
				var p=CENTER+dir*ring+dir.orthogonal()*spread
				spawn(t,"slime" if i==0 or state.phase==0 else "eye",p,1.6+0.25*i)
		state.notice("第 %d 波海潮 · 守住领地"%state.wave_index,1)
		state.audio("alarm")
	if state.elapsed>=state.next_arm:
		state.next_arm=state.elapsed+[50,36,26,19][state.phase]
		for t in state.teams:
			var aim=state.economy.first(t,"hall")
			if state.phase>1 and t.buildings.size()>2 and state.rng.randf()<0.54:
				aim=t.buildings[state.rng.randi_range(1,t.buildings.size()-1)]
			var toward=(t.base-CENTER).normalized()
			var tentacle_pos=CENTER+toward*([620.0,510.0,390.0,260.0][state.phase])+toward.orthogonal()*state.rng.randf_range(-54.0,54.0)
			spawn(t,"tentacle",tentacle_pos,2.8)
		state.notice("潮渊触手即将破水",3)
	if state.phase>=1 and state.elapsed>state.next_weather:
		state.next_weather=state.elapsed+34.0
		state.storm_time=12
		state.storm=Vector2.from_angle(state.rng.randf()*TAU)*300
	state.storm_time=maxf(0,state.storm_time-dt)
	for m in state.monsters.duplicate():
		var t=state.teams[m.target]
		m.age+=dt
		m.flash-=dt
		if m.warn>0:
			m.warn-=dt
			continue
		m.hit-=dt
		m.strike-=dt
		var b=state.economy.closest(t,t.buildings,m.p)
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
				m.p=m.p.move_toward(aim.p,dt*(54+state.phase*9))
				continue
		if m.hit<=0:
			m.hit=1.8 if tent else 1.5
			m.strike=0.55
			var damage=roundi((12+state.phase*2)*(1.55 if tent else 1.0)*(1.20 if night() else 1.0))
			if (aim is Model.Building):state.combat.damage_building(t,aim,damage)
			else:
				state.combat.hit(aim,damage,m.team)
		if m.age>24 or (tent and m.age>13):
			t.threats.erase(m)
			state.monsters.erase(m)
			state.lookup.erase(m.id)
			m.hp=0
			state.emit("splash",m.p)

func night()->bool:
	var state=_owner.get_ref()
	return fmod(state.elapsed,125.0)>89.0

func riptide():
	var g=_owner.get_ref()
	if g.turn==surge_at:
		var in_range=false
		for t in g.teams:
			for u in t.people:
				if not g.combat.can_select(u) or u.p.length()>862:continue
				g.emit("breaker",u.p,2.5,"",t.id)
				incoming.append(u.p)
				if t.id==g.viewer:in_range=true
				break
		if in_range:g.notice("湖岸涌潮 · 避开红圈",1)
	if g.turn==surge_at+50:
		for p in incoming:
			g.emit("splash",p,0.62)
			for t in g.teams:
				for u in t.people.duplicate():
					if g.combat.can_select(u) and p.distance_to(u.p)<139:g.combat.hit(u,12+g.phase*3,-1)
		incoming.clear()
		surge_at=g.turn+[540,470,420,360][g.phase]

func finale():
	var g=_owner.get_ref()
	# Practice starts with a small force on all four banks.
	for t in g.teams:
		var group=g.combat.troops_of(t).slice(0,3)
		for i in group.size():
			var u=group[i]
			var dest=-R.VEC[t.id].normalized().rotated((i-1)*0.14)*704
			u.p=g.spot(t.id,g.movement.near_tile(t,g.cell(t.id,dest)))
		g.movement.send(t,group,"boss",Vector2.ZERO)
