@tool
class_name MovementSystem
extends "res://game/domain/systems/match_system.gd"
const Valley=preload("res://game/valley.gd")
const RANK={"spear":0,"sword":1,"raider":2,"lord":3,"bow":4,"mage":5,"monk":6}

func rebuild_paths(t:Dictionary):
	var state=_owner.get_ref()
	var g:AStarGrid2D=t.route
	if not state.meadow:
		for x in range(-10,10):
			for y in range(-6,6):
				var c=Vector2i(x,y)
				g.set_point_solid(c,not R.ground(c) or t.occupied.has(c))
	for u in t.people:
		if u.away:continue
		var from=state.cell(t.id,u.p)
		if not walkable(t,from):
			u.p=state.spot(t.id,near_tile(t,from))
		if u.path.size()>0:
			go(t,u,u.target)
	if not walkable(t,state.cell(t.id,t.flag)):
		t.flag=state.spot(t.id,near_tile(t,state.cell(t.id,t.flag)))
	for f in t.wanderers:
		if not walkable(t,state.cell(t.id,f.p)):
			f.p=state.spot(t.id,near_tile(t,state.cell(t.id,f.p)))
			if t.recruit!=null and t.recruit.id==f.id:go(t,t.lord,f.p)
	for b in t.buildings:
		if b.kind=="wall" and b.get("gate",false):
			state.field.set_solid(state.absolute(t.id,b.tile),not b.get("open",false))

func walkable(t:Dictionary,c:Vector2i)->bool:
	var state=_owner.get_ref()
	if not state.meadow:return R.ground(c) and not t.occupied.has(c)
	var q=state.absolute(t.id,c)
	if not state.field.open_tile(q):return false
	var occupied=state.occupied_all.get(q)
	if occupied==null:return true
	if occupied.kind=="wall":
		# Unfinished walls are scaffolds and remain passable. A completed
		# wall blocks everyone, while its own open gate remains usable.
		if occupied.build<1.0:return true
		return occupied.get("gate",false) and occupied.team==t.id
	return true

func near_tile(t:Dictionary,c:Vector2i,origin:=Vector2.INF)->Vector2i:
	var state=_owner.get_ref()
	if walkable(t,c):return c
	var best=Vector2i.ZERO
	var low=INF
	for r in range(1,18):
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				if abs(x)!=r and abs(y)!=r:continue
				var q=c+Vector2i(x,y)
				if not walkable(t,q):continue
				var score=state.spot(t.id,q).distance_squared_to(origin) if origin!=Vector2.INF else float(x*x+y*y)
				if score<low:
					best=q
					low=score
		if low<INF:return best
	return best

func _get_path(t:Dictionary,from:Vector2i,to:Vector2i)->PackedVector2Array:
	var state=_owner.get_ref()
	var sealed=[]
	if state.meadow:
		for side in state.teams:
			for gate in side.buildings:
				if gate.kind=="wall" and gate.get("gate",false) and gate.get("open",false) and gate.team!=t.id:
					state.field.set_solid(state.absolute(side.id,gate.tile),true)
					sealed.append(gate)
	var path:PackedVector2Array=t.route.get_point_path(state.absolute(t.id,from),state.absolute(t.id,to)) if state.meadow else t.route.get_point_path(from,to)
	for gate in sealed:state.field.set_solid(state.absolute(gate.team,gate.tile),false)
	return path

func go(t:Dictionary,u:Dictionary,dest:Vector2):
	var state=_owner.get_ref()
	u.target=dest
	var cur=state.cell(t.id,u.p)
	var requested_end=state.cell(t.id,dest)
	var end=requested_end
	if not walkable(t,cur):cur=near_tile(t,cur)
	if state.meadow:
		# A direct order can cross a closed gate even when the navigation graph
		# finds a longer route around the wall. Detect that segment explicitly so
		# automatic gates respond to the player's intended path immediately.
		for gate in t.buildings:
			if u.kind=="worker" and u.task in ["travel","labor","return"]:continue
			if gate.kind!="wall" or not gate.get("gate",false) or gate.get("open",false) or not gate.get("auto_gate",false) or gate.build<1.0:continue
			var closest=Geometry2D.get_closest_point_to_segment(gate.p,u.p,dest)
			if closest.distance_to(gate.p)<72.0 and u.p.distance_to(dest)>96.0:
				gate.open=true
				gate.passage_until=state.elapsed+2.4
				state.field.set_solid(state.absolute(t.id,gate.tile),false)
				rebuild_paths(t)
	# Try the requested destination first. A closed gate makes this path fail,
	# which is the signal used below to open automatic gates before choosing a
	# nearby fallback tile for occupied buildings.
	var path:PackedVector2Array=[]
	var probe_gate=walkable(t,requested_end)
	if probe_gate:path=_get_path(t,cur,requested_end)
	if path.is_empty() and state.meadow and probe_gate:
		# A closed automatic gate can be the only missing edge in an otherwise
		# valid route. Open candidate gates, rebuild the grid, and try the real
		# destination again. This makes worker and military pathing reopen a gate
		# after it has already completed one passage.
		for gate in t.buildings:
			if u.kind=="worker" and u.task in ["travel","labor","return"]:continue
			if gate.kind!="wall" or not gate.get("gate",false) or gate.get("open",false) or not gate.get("auto_gate",false):continue
			gate.open=true
			gate.passage_until=state.elapsed+2.4
			state.field.set_solid(state.absolute(t.id,gate.tile),false)
			path=_get_path(t,cur,requested_end)
			if path.is_empty():
				end=near_tile(t,requested_end,u.p)
				path=_get_path(t,cur,end)
			if not path.is_empty():break
	if path.is_empty():
		if not walkable(t,end):
			end=near_tile(t,end,u.p)
			dest=state.spot(t.id,end)
		path=_get_path(t,cur,end)
	if path.size()>1:path.remove_at(0)
	if path.is_empty():
		u.path.clear()
		u.repath=true
		return
	else:path[path.size()-1]=dest
	u.path=path
	u.repath=false

func walk(u:Dictionary,dt:float,speed:float)->bool:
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

func pose(u:Dictionary,anim:String):
	if u.anim!=anim:
		u.anim=anim
		u.anim_time=0.0

func assign_formation(t:Dictionary):
	var n=0
	for u in t.people:
		if u.kind not in R.TROOPS or u.away:continue
		var a=TAU*(n%6)/6.0
		var r=55+38*int(n/6)
		u.personal=Vector2(cos(a),sin(a))*r
		u.next=0
		n+=1

func _lord(t:Dictionary,u:Dictionary,dt:float):
	var state=_owner.get_ref()
	if t.recruit==null:
		move(t,u,dt)
		return
	walk(u,dt,255)
	if u.p.distance_to(t.recruit.p)<52:
		var v=state.unit(t,"worker",t.recruit.p)
		v.labor=(t.villagers-1)%4
		t.wanderers.erase(t.recruit)
		t.recruit=null
		t.minion_time=12
		u.anchor=u.p
		u.cmd="hold"
		state.emit("coin",u.p,0.8,"",t.id,v.p)
		if t.id==state.viewer:
			state.audio("finish")
			state.notice("流民加入 · 居民 %d 人"%t.villagers,state.viewer)

func direct(t:Dictionary,p:Vector2)->bool:
	var state=_owner.get_ref()
	if state.ground(t.id,state.cell(t.id,p)):
		if t.recruit!=null:
			t.res[0]+=6
			t.recruit=null
		go(t,t.lord,p)
		state.emit("ring",p,0.4,"",t.id)
		return true
	return false

func receive(t:Dictionary,order:String,ids:Array,x:int,y:int)->String:
	var g=_owner.get_ref()
	var list=[]
	var ids_seen={}
	for id in ids:
		if ids_seen.has(id):continue
		ids_seen[id]=true
		var u=g.lookup.get(id)
		if u==null or u.team!=t.id:continue
		if order=="rallycamp" and u.kind=="camp":
			var p=Vector2(x,y)
			if not g.ground(t.id,g.cell(t.id,p)):return "请选择陆地"
			u.rally=p
			if t.id==g.viewer:g.emit("ring",p,0.64,"",t.id)
			return ""
		if u.has("cmd") and g.combat.can_select(u):list.append(u)
	if list.is_empty():return "请先框选军队或领主"
	if order=="stance":
		for u in list:
			u.stance=clampi(x,0,2)
			u.foe=0
			u.scan=0.0
			if u.stance==2:
				u.anchor=u.p
				u.cmd="hold"
				u.path.clear()
				u.walk=false
		return ""
	var target=null
	var pos=Vector2(x,y)
	if order in ["capture","follow","attack"]:
		target=g.lookup.get(x)
		if target==null:return "目标已离开"
		if order=="capture" and not target.has("poi"):return "请选择据点"
		if order=="capture" and not list.any(func(v):return v.kind in R.TROOPS):return "需要至少一名士兵占领"
		if order=="attack" and (target.team==t.id or not target.has("hp") or target.kind=="worker"):return "请选择敌军或敌方建筑"
		if order=="follow" and (target.team!=t.id or not target.has("cmd")):return "只能跟随友军"
		pos=target.p
	if order=="boss":
		pos=Vector2.ZERO
	if order=="march" and not g.ground(t.id,g.cell(t.id,pos)):return "请选择可通行的陆地"
	send(t,list,order,pos,target)
	if t.id==g.viewer:
		g.emit("ring",pos,0.58,"",t.id)
		g.audio("select")
	return ""

func send(t:Dictionary,list:Array,order:String,pos:Vector2,target=null):
	var g=_owner.get_ref()
	if list.is_empty():return
	var at=Vector2.ZERO
	list.sort_custom(func(a,b):return RANK[a.kind]<RANK[b.kind] if a.kind!=b.kind else a.id<b.id)
	for u in list:at+=u.p
	at/=list.size()
	var forward=at.direction_to(pos)
	if forward==Vector2.ZERO:forward=Vector2.UP
	var right=forward.orthogonal()
	var columns=ceili(sqrt(list.size()*1.45))
	var rows=ceili(float(list.size())/columns)
	var taken={}
	var slowest=300.0
	for u in list:slowest=minf(slowest,Content.groups.heroes[u.race].stats[4] if u.kind=="lord" else g.combat.unit_stats(u)[4])
	for i in list.size():
		var u=list[i]
		if order=="follow" and target.id==u.id:continue
		if u.kind=="lord" and t.recruit!=null:
			t.recruit=null
			t.res[0]+=6
		var row=int(i/columns)
		var width=mini(columns,list.size()-row*columns)
		var offset=right*(i%columns-(width-1)*0.5)*51.0+forward*((rows-1)*0.5-row)*53.0
		var dest=pos+offset
		if order=="capture":
			var angle=TAU*i/maxi(4,list.size())+forward.angle()+PI
			dest=pos+Vector2.from_angle(angle)*(112+47*int(i/12))
		elif order=="boss":
			var radial=-forward
			var arc=(i-(list.size()-1)*0.5)*minf(0.118,2.5/list.size())
			var dist=10.65 if u.kind in ["bow","mage","monk"] else 9.45
			dest=radial.rotated(arc)*dist*Vector2(64,59)
		elif order=="hold":dest=u.p
		var cell=g.cell(t.id,dest)
		if not walkable(t,cell) or taken.has(cell):
			var candidate=cell
			var best=INF
			for ring in range(0,12):
				for x in range(-ring,ring+1):
					for y in range(-ring,ring+1):
						if maxi(absi(x),absi(y))!=ring:continue
						var q=cell+Vector2i(x,y)
						if taken.has(q) or not walkable(t,q):continue
						var p=g.spot(t.id,q)
						var rank=p.distance_to(dest)+0.05*p.distance_to(u.p)
						if rank<best:
							best=rank
							candidate=q
				if best<INF:break
			cell=candidate
			dest=g.spot(t.id,cell)
		taken[cell]=true
		u.cmd=order
		u.scan=0.0
		u.hold=0.0
		u.foe=0
		u.slot=offset
		u.next=0.0
		u.mark=target.id if target!=null else 0
		u.anchor=dest
		u.follow_speed=slowest*1.12 if list.size()>1 else 0.0
		if order=="hold":
			u.path.clear()
			u.walk=false
		else:go(t,u,dest)

func _walk_to(u,dt,speed):
	var g=_owner.get_ref()
	walk(u,dt,speed)
	pose(u,"run" if u.walk else "idle")
	if u.walk and u.dust<=0 and u.kind!="worker":
		u.dust=0.46
		if u.kind=="lord" or (u.id+g.turn)%3==0:g.emit("dust",u.p,0.28)

func move(t:Dictionary,u:Dictionary,dt:float):
	var g=_owner.get_ref()
	if u.hold>0:return
	var is_lord=u.kind=="lord"
	var stats=Content.groups.heroes[u.race].stats if is_lord else g.combat.unit_stats(u)
	var speed=stats[4]*1.12*u.get("speed_scale",1.0)
	u.scan-=dt
	u.dust-=dt
	var target=g.lookup.get(u.mark)
	if u.cmd in ["attack","follow"] and (target==null or target.get("away",false) or target.hp<=0):
		u.cmd="hold"
		u.anchor=u.p
		u.mark=0
		u.foe=0
		u.path.clear()
	if u.cmd=="attack":u.foe=target.id
	elif u.scan<=0:
		u.scan=0.26+0.03*(u.id%5)
		var r=[386,252,stats[2]*u.get("range_scale",1.0)+16][u.stance]
		if u.cmd=="march" and not u.path.is_empty():r=stats[2] if u.stance==0 else 0
		if u.cmd in ["capture","boss","follow"] and u.anchor.distance_to(u.p)>296:r=stats[2]+18
		if u.cmd=="idle" and not is_lord and u.stance!=2:r=438
		var m=g.combat.enemy(t,u.p,r,g.meadow,u.stance==0) if r>0 else null
		if m!=null and u.stance==1 and u.cmd!="idle" and u.p.distance_to(u.anchor)>425:m=null
		var old=u.foe
		u.foe=m.id if m!=null else 0
		if u.foe!=old:
			u.next=0.0
			if u.foe==0 and u.cmd!="idle" and u.stance!=2:go(t,u,u.anchor)
	var foe=g.lookup.get(u.foe)
	if foe!=null and foe.hp>0 and not foe.get("away",false):
		var reach=stats[2]
		if foe.has("build"):reach+=32*maxi(R.area(foe.kind).x,R.area(foe.kind).y)
		elif foe.has("warn"):reach+=43
		if u.p.distance_to(foe.p)<=reach:
			u.walk=false
			u.path.clear()
			u.face=1 if foe.p.x>u.p.x else -1
			g.combat.strike(t,u,foe,stats)
		elif u.stance!=2 or u.cmd=="attack":
			if u.next<=0:
				go(t,u,foe.p)
				u.next=0.42
			_walk_to(u,dt,speed)
		return
	if u.cmd=="follow" and u.next<=0:
		u.next=0.45
		u.anchor=target.p+u.slot+Vector2(0,65)
		if u.p.distance_to(u.anchor)>66:go(t,u,u.anchor)
	if u.cmd=="idle" and not is_lord and u.next<=0:
		var off=Vector2.ZERO if t.flagged else Vector2(g.rng.randf_range(-64,64),g.rng.randf_range(-64,64))
		u.anchor=t.flag+u.personal+off
		go(t,u,u.anchor)
		u.next=g.rng.randf_range(3,5)
	if u.cmd=="boss" and u.path.is_empty() and u.p.length()<885:
		u.walk=false
		u.face=-signf(u.p.x)
		g.combat.strike(t,u,null,stats)
		return
	if not u.path.is_empty():
		if u.follow_speed>0 and u.p.distance_to(u.anchor)>190:speed=minf(speed,u.follow_speed)
		_walk_to(u,dt,speed*(0.75 if u.cmd=="idle" else 1.0))
	else:
		u.walk=false
		pose(u,"idle")
		if u.cmd=="march":u.cmd="hold"
		if u.hp<u.max and g.turn%60==0:u.hp+=1

func space_out():
	var g=_owner.get_ref()
	for t in g.teams:
		var units=g.combat.troops_of(t,true)
		for i in units.size():
			var a=units[i]
			for j in range(i+1,units.size()):
				var b=units[j]
				var delta:Vector2=b.p-a.p
				var reach=43.0 if a.kind=="lord" or b.kind=="lord" else 34.0
				if delta.length_squared()>reach*reach:continue
				var d=delta.length()
				var direction=delta/d if d>0.1 else Vector2.from_angle((a.id%8)*PI/4.0)
				var push=direction*minf(2.0,(reach-d)*0.30)
				var ac=Valley.tile(a.p-push)
				var bc=Valley.tile(b.p+push)
				if g.field.open_tile(ac) and ac==Valley.tile(a.p):a.p-=push
				if g.field.open_tile(bc) and bc==Valley.tile(b.p):b.p+=push

func reroute(t:Dictionary,b:Dictionary):
	var g=_owner.get_ref()
	for u in t.people:
		if u.away:continue
		if not walkable(t,g.cell(t.id,u.p)):
			u.p=g.spot(t.id,near_tile(t,g.cell(t.id,u.p)))
		if u.path.size()==0:continue
		for point in u.path:
			if point.distance_squared_to(b.p)<16384:
				go(t,u,u.target)
				break
