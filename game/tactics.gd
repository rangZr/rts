@tool
extends RefCounted
## Selection orders, formations and map objectives shared by all human slots.
const R=preload("res://game/rules.gd")
const Content=preload("res://game/content_registry.gd")
const Valley=preload("res://game/valley.gd")
const OPS=["march","attack","follow","capture","boss","stance","hold","rallycamp","wall"]
const RANK={"spear":0,"sword":1,"raider":2,"lord":3,"bow":4,"mage":5,"monk":6}
const FIGHTER=[155,20,69,1.05,218]
var buckets={}

func unit_stats(u:Dictionary)->Array:
	var definition=Content.get_unit_def(str(u.get("content_id","")))
	if definition!=null:return [int(definition.hp),int(definition.attack),int(definition.attack_range),float(definition.attack_interval),int(definition.speed)]
	return R.SOLDIER.get(str(u.kind),R.SOLDIER["sword"])

func init_unit(u:Dictionary):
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
		u.max=FIGHTER[0]
		u.hp=u.max

func troops_of(t:Dictionary,with_lord:=false)->Array:
	var arr=[]
	for u in t.people:
		if can_select(u) and (with_lord or u.kind!="lord"):arr.append(u)
	return arr

func can_select(u:Dictionary)->bool:
	return not u.away and u.hp>0 and (u.kind in R.TROOPS or u.kind=="lord")

func site(g,t:Dictionary,k:String,c:Vector2i,paths:bool)->String:
	var map=g.field
	var size=R.area(k)
	var at=g.spot(t.id,c,size)
	var root=g.absolute(t.id,c)
	if absf(at.x)>3920 or absf(at.y)>3920:return "无法在边界建造"
	var allowed=at.distance_squared_to(t.base)<pow(690+76*t.level,2)
	if not allowed:
		for b in t.buildings:
			if b.build<1 or b.kind not in ["beacon","outpost","guard","wall"]:continue
			if at.distance_squared_to(b.p)<pow(448 if b.kind=="outpost" else 290,2):
				allowed=true
				break
	for s in g.posts:
		var d=at.distance_to(s.p)
		if d<174:return "请为据点留出占领空间"
		if d<=536 and s.team==t.id:allowed=true
	if not allowed:return "超出领地 · 请先占领附近据点"
	for x in size.x:
		for y in size.y:
			var v=root+Vector2i(x,y)
			if not map.land(v) or map.bridges.has(v):return "请避开河道和桥梁"
			if not map.open_tile(v):return "这里已有建筑或障碍"
	if not paths:return ""
	# Verify access to every face around the new footprint, without a map-wide flood.
	var area=Rect2i(root,size)
	var rim=area.grow(1)
	var perimeter=[]
	for x in range(rim.position.x,rim.end.x):
		for y in range(rim.position.y,rim.end.y):
			var p=Vector2i(x,y)
			if not area.has_point(p) and map.open_tile(p):perimeter.append(p)
	if perimeter.is_empty():return "需为居民留出通路"
	var open=[perimeter[0]]
	var visited={perimeter[0]:true}
	var bounds=area.grow(7)
	while not open.is_empty():
		var one=open.pop_front()
		perimeter.erase(one)
		if perimeter.is_empty():break
		for dir in Valley.DIRS:
			var p=one+dir
			if not area.has_point(p) and bounds.has_point(p) and not visited.has(p) and map.open_tile(p):
				visited[p]=true
				open.append(p)
	if not perimeter.is_empty():return "需为居民留出通路"
	for obj in t.buildings+t.sources.slice(0,2):
		if obj.p.distance_to(at)>300:continue
		var foot=R.area(obj.kind)
		var pos=g.absolute(t.id,obj.tile)
		var access=false
		for x in range(-1,foot.x+1):
			for y in range(-1,foot.y+1):
				var q=pos+Vector2i(x,y)
				if not area.has_point(q) and map.open_tile(q):access=true
		if not access:return "请保留相邻建筑的出入口"
	return ""

func receive(g,t:Dictionary,k:String,x:int,y:int)->String:
	var bits=k.split("~")
	if bits.size()<2 or not bits[0] in OPS or bits.size()>65:return "无效指令"
	var order=bits[0]
	var list=[]
	var ids_seen={}
	for i in range(1,bits.size()):
		var id=int(bits[i])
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
		if u.has("cmd") and can_select(u):list.append(u)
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
	send(g,t,list,order,pos,target)
	if t.id==g.viewer:
		g.emit("ring",pos,0.58,"",t.id)
		g.audio("select")
	return ""

func send(g,t:Dictionary,list:Array,order:String,pos:Vector2,target=null):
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
	for u in list:slowest=minf(slowest,FIGHTER[4] if u.kind=="lord" else unit_stats(u)[4])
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
		if not g.walkable(t,cell) or taken.has(cell):
			var candidate=cell
			var best=INF
			for ring in range(0,12):
				for x in range(-ring,ring+1):
					for y in range(-ring,ring+1):
						if maxi(absi(x),absi(y))!=ring:continue
						var q=cell+Vector2i(x,y)
						if taken.has(q) or not g.walkable(t,q):continue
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
		else:g.go(t,u,dest)

func refresh_buckets(g):
	buckets.clear()
	for t in g.teams:
		for u in t.people:
			if can_select(u):_register(u)
		for b in t.buildings:_register(b)
	for m in g.monsters:
		if m.get("warn",0.0)<=0:_register(m)

func _register(obj:Dictionary):
	var key=Vector2i((obj.p/448).floor())
	if not buckets.has(key):buckets[key]=[]
	buckets[key].append(obj)

func enemy(t:Dictionary,p:Vector2,r:float,other:bool,buildings:=true):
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
				if v.get("guardian",false):
					# Neutral point guardians are persistent combat units. They are
					# valid targets on the meadow map and do not use warning timers.
					if not other:continue
				elif v.has("warn"):
					if v.target!=t.id or v.warn>0:continue
				elif not other or v.get("away",false):continue
				if v.has("build") and (not buildings or (v.kind=="hall" and v.hp==1)):continue
				var d=p.distance_squared_to(v.p)
				if d>r*r:continue
				# When a player enemy is also in range, defensive emplacements
				# prioritize the invading army. Guardians remain valid fallback
				# targets once no hostile player unit is nearby.
				if v.get("guardian",false):d+=70000
				if v.has("build"):d+=65000
				if d<low:
					low=d
					best=v
	return best

func hit(g,v:Dictionary,amount:int,source:int):
	if v.hp<=0:return
	if v.team>=0 and v.kind=="lord" and g.teams[v.team].get("hero_shield",0.0)>0.0:
		amount=roundi(amount*0.55)
	if v.get("guardian",false):
		g.guardian_struck(v,amount,source)
		return
	if v.has("warn"):
		g._struck(v,amount,source)
		return
	if v.get("away",false):return
	var t=g.teams[v.team]
	if v.has("build"):
		g._dent(t,v,amount)
		return
	v.hp-=amount
	v.hurt=0.14
	g.emit("hit",v.p-Vector2(0,25),0.27,"",source)
	if v.hp>0:return
	g.emit("dust",v.p)
	v.hp=0
	if v.kind=="lord":
		v.away=true
		v.revive=g.revive_time(t)
		v.path.clear()
		v.cmd="idle"
		v.foe=0
		if t.recruit!=null:
			t.res[0]+=6
			t.recruit=null
		if v.team==g.viewer:g.notice("领主负伤 · %.0f 秒后在主城返回"%v.revive,t.id)
	else:
		if v.kind!="worker":t.army-=1
		g.make_corpse(v,v.team)
		t.people.erase(v)
		g.lookup.erase(v.id)
		g._assign_formation(t)
	if source>=0 and source!=t.id:
		g.teams[source].res[0]+=2
		if g.teams[source].race==3:g.teams[source].soul+=1
		g.hero_xp(g.teams[source],8)

func _walk_to(g,u,dt,speed):
	g._walk(u,dt,speed)
	g._pose(u,"run" if u.walk else "idle")
	if u.walk and u.dust<=0 and u.kind!="worker":
		u.dust=0.46
		if u.kind=="lord" or (u.id+g.turn)%3==0:g.emit("dust",u.p,0.28)

func _strike(g,t,u,v,stats):
	if u.cool>0:
		g._pose(u,"idle")
		return
	var lord=t.lord
	var aura_radius=190.0+(30.0 if "royal_banner" in t.items else 0.0)
	var aura=1.25 if u.kind!="lord" and not lord.away and u.p.distance_to(lord.p)<aura_radius else 1.0
	var hero_bonus=1.0
	if t.get("hero_boost",0.0)>0.0 and u.kind!="lord":hero_bonus=1.22
	var counter_bonus:=0
	var definition=Content.get_unit_def(str(u.get("content_id","")))
	if definition!=null and v!=null:
		var defenses=v.get("defense_tags",[])
		if v.has("build"):defenses=["建筑"]
		elif v.has("warn"):defenses=["巨兽"] if v.kind in ["kraken","tentacle"] else ["轻型"]
		for defense in defenses:counter_bonus+=int(definition.counter_damage.get(defense,0))
	var tag_mult=1.0 if definition!=null else _tag_multiplier(u,v)
	var military_bonus:float=1.0+float(t.tech.get("navy",0))*0.2 if t.race!=0 else 1.0
	var damage=roundi((stats[1]+counter_bonus)*u.get("damage_scale",1.0)*aura*hero_bonus*military_bonus*tag_mult)
	u.cool=stats[3]
	u.hold=0.43
	g._pose(u,"attack")
	if v==null:
		if g.meadow and not g.boss_shore(u.p):
			# Moving toward the assigned boss shoreline is handled by move().
			return
		# Tentacle hits and aimed volleys transfer a fraction of unit damage through the shell.
		u.cool=stats[3]+1.75
		var dist=u.p.distance_to(Vector2.ZERO)
		var shot=roundi(damage*0.27)
		if u.kind in ["sword","spear","raider","lord"]:
			var limb=u.p.normalized()*minf(u.p.length()-26,528)
			g.emit("limb",limb,0.84,"",t.id)
			g.missile(t.id,u.kind,limb,g.CENTER,shot,maxf(0.35,dist/850.0))
		else:g.missile(t.id,u.kind,u.p-Vector2(0,30),g.CENTER,shot,maxf(0.34,dist/680.0))
	elif u.kind in ["bow","monk","mage"]:
		g.missile(t.id,u.kind,u.p-Vector2(0,34),v.p,damage,0.29,v)
	else:hit(g,v,damage,t.id)
	if u.kind=="monk":
		for other in t.people:
			if can_select(other) and other.hp<other.max and u.p.distance_to(other.p)<216:
				other.hp=mini(other.max,other.hp+13)
				g.emit("heal",other.p,0.55)
				break

func _tag_multiplier(u:Dictionary,v):
	if v==null:return 1.0
	var defense=v.get("defense_tags",[])
	if v.has("build"):
		defense=["建筑"]
	elif v.has("warn"):
		defense=["巨兽"] if v.kind in ["kraken","tentacle"] else ["轻型"]
	for attack in u.get("attack_tags",[]):
		for target in defense:
			if attack=="反"+target:return 1.35
	return 1.0

func move(g,t:Dictionary,u:Dictionary,dt:float):
	if u.hold>0:return
	var is_lord=u.kind=="lord"
	var stats=FIGHTER if is_lord else unit_stats(u)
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
		var m=enemy(t,u.p,r,g.meadow,u.stance==0) if r>0 else null
		if m!=null and u.stance==1 and u.cmd!="idle" and u.p.distance_to(u.anchor)>425:m=null
		var old=u.foe
		u.foe=m.id if m!=null else 0
		if u.foe!=old:
			u.next=0.0
			if u.foe==0 and u.cmd!="idle" and u.stance!=2:g.go(t,u,u.anchor)
	var foe=g.lookup.get(u.foe)
	if foe!=null and foe.hp>0 and not foe.get("away",false):
		var reach=stats[2]
		if foe.has("build"):reach+=32*maxi(R.area(foe.kind).x,R.area(foe.kind).y)
		elif foe.has("warn"):reach+=43
		if u.p.distance_to(foe.p)<=reach:
			u.walk=false
			u.path.clear()
			u.face=1 if foe.p.x>u.p.x else -1
			_strike(g,t,u,foe,stats)
		elif u.stance!=2 or u.cmd=="attack":
			if u.next<=0:
				g.go(t,u,foe.p)
				u.next=0.42
			_walk_to(g,u,dt,speed)
		return
	if u.cmd=="follow" and u.next<=0:
		u.next=0.45
		u.anchor=target.p+u.slot+Vector2(0,65)
		if u.p.distance_to(u.anchor)>66:g.go(t,u,u.anchor)
	if u.cmd=="idle" and not is_lord and u.next<=0:
		var off=Vector2.ZERO if t.flagged else Vector2(g.rng.randf_range(-64,64),g.rng.randf_range(-64,64))
		u.anchor=t.flag+u.personal+off
		g.go(t,u,u.anchor)
		u.next=g.rng.randf_range(3,5)
	if u.cmd=="boss" and u.path.is_empty() and u.p.length()<885:
		u.walk=false
		u.face=-signf(u.p.x)
		_strike(g,t,u,null,stats)
		return
	if not u.path.is_empty():
		if u.follow_speed>0 and u.p.distance_to(u.anchor)>190:speed=minf(speed,u.follow_speed)
		_walk_to(g,u,dt,speed*(0.75 if u.cmd=="idle" else 1.0))
	else:
		u.walk=false
		g._pose(u,"idle")
		if u.cmd=="march":u.cmd="hold"
		if u.hp<u.max and g.turn%60==0:u.hp+=1

func maintain(g,t:Dictionary,dt:float):
	var l=t.lord
	if l.revive>0:
		l.revive-=dt
		if l.revive<=0:
			l.hp=l.max
			l.away=false
			l.p=g.spot(t.id,g.near_tile(t,Vector2i.ZERO))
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


func guardian_step(g,dt:float):
	for m in g.monsters.duplicate():
		if not m.get("guardian",false) or m.hp<=0:continue
		m.age+=dt
		m.flash=maxf(0.0,m.flash-dt)
		m.hit=maxf(0.0,m.hit-dt)
		var post=g.lookup.get(m.post_id)
		if post==null or post.team>=0:continue
		var target=null
		var best=INF
		for t in g.teams:
			for u in t.people:
				if not can_select(u):continue
				var d=u.p.distance_squared_to(post.p)
				if d>Valley.RADIUS*Valley.RADIUS:continue
				if d<best:
					best=d
					target=u
		if target!=null:
			var dist=m.p.distance_to(target.p)
			if dist>54.0:
				m.p=m.p.move_toward(target.p,dt*(58.0+post.get("guard_level",1)*7.0))
				m.strike=0.0
			elif m.hit<=0.0:
				m.hit=1.15
				m.strike=0.48
				g.troops.hit(g,target,roundi(9.0+post.get("guard_level",1)*3.0),-1)
			else:
				m.strike=0.0
			var home=post.p+Vector2.from_angle(float(m.id))*36.0
			if m.p.distance_to(home)>10.0:m.p=m.p.move_toward(home,dt*42.0)

func objectives(g,dt:float):
	guardian_step(g,dt)
	for s in g.posts:
		# Neutral guardians must be cleared before the capture clock starts.
		if s.team<0 and s.get("guards_left",0)>0:
			continue
		if s.team<0 and s.get("cleanup",0.0)>0.0:
			s.cleanup=maxf(0.0,s.cleanup-dt)
			continue
		var sides=[0,0,0,0]
		var active=0
		var one=-1
		for t in g.teams:
			for u in t.people:
				if u.kind not in R.TROOPS or not can_select(u):continue
				if u.p.distance_squared_to(s.p)>Valley.RADIUS*Valley.RADIUS:continue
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
				g.hero_xp(g.teams[one],20)
				if s.kind=="relic":g.grant_relic_item(g.teams[one])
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
				if s.reward>=42 and g.has_room(t):
					s.reward=0
					var p=g.spot(t.id,g.near_tile(t,g.cell(t.id,s.p+Vector2(0,102))))
					var v=g.unit(t,"raider",p)
					v.cmd="hold"
					g.emit("ring",p,1.0,"",s.team)
					if t.id==g.viewer:g.notice("雇佣兵已在营地报到",t.id)
			"fort":
				s.charge-=dt
				if s.charge<=0:
					s.charge=1.45
					var v=enemy(t,s.p,378,true,false)
					if v!=null:g.missile(t.id,"bow",s.p-Vector2(0,96),v.p,24,0.32,v)

func plan(g,t:Dictionary,dt:float):
	var free=[]
	var living=troops_of(t)
	var home=0
	var held=0
	for s in g.posts:
		if s.team==t.id:held+=1
	for u in living:
		if u.cmd=="capture":
			var site=g.lookup.get(u.mark)
			if site==null or site.team!=t.id or site.contested:continue
			if site.kind=="gold" and t.campaign==1 and g.elapsed<39:continue
			if site.team==t.id and g.count(t,"outpost")==0 and g.elapsed>106 and g.can(t,"outpost")=="" and not t.buildings.any(func(b):return b.kind=="outpost"):
				var place=g.cell(t.id,site.p+Vector2(270,177))
				if g.check_site(t,"outpost",place)=="":g.build(t,"outpost",place)
		if u.cmd=="attack" or u.cmd=="boss":continue
		if u.p.distance_to(t.base)<700 and home<(1 if g.elapsed<35 else 2):
			home+=1
			continue
		free.append(u)
	if free.size()<2 and g.phase<3:return
	if free.is_empty():return
	if g.phase==3 or (t.campaign>1 and t.campaign%3==2):
		send(g,t,free,"boss",Vector2.ZERO)
		t.campaign+=1
		return
	if t.campaign>0 and (t.campaign%4==3 or (t.id==1 and t.campaign==2)):
		var target=g.teams[(t.id+(3 if t.id==1 else 1))%4]
		var b=g.first(target,"camp")
		if b==null:b=g.first(target,"hall")
		send(g,t,free,"attack",b.p,b)
		t.campaign+=1
		return
	var dest=null
	var rank=INF
	for s in g.posts:
		if s.team==t.id:continue
		var d=s.p.distance_to(t.base)+0.32*s.p.distance_to(free[0].p)
		if s.team!=-1:d+=1400.0
		if t.campaign>1 and s.kind=="fort":d-=920.0
		if t.id==2 and s.kind=="merc":d-=360
		if t.id==3 and s.kind=="relic":d-=670
		if d<rank:
			rank=d
			dest=s
	if dest!=null:
		send(g,t,free,"capture",dest.p,dest)
		t.campaign+=1

# Local collision steering. Small corrections leave A* in charge of the route.
func space_out(g):
	for t in g.teams:
		var units=troops_of(t,true)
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

func reroute(g,t:Dictionary,b:Dictionary):
	for u in t.people:
		if u.away:continue
		if not g.walkable(t,g.cell(t.id,u.p)):
			u.p=g.spot(t.id,g.near_tile(t,g.cell(t.id,u.p)))
		if u.path.size()==0:continue
		for point in u.path:
			if point.distance_squared_to(b.p)<16384:
				g.go(t,u,u.target)
				break

var surge_at=440
var incoming=[]
func riptide(g):
	if g.turn==surge_at:
		var in_range=false
		for t in g.teams:
			for u in t.people:
				if not can_select(u) or u.p.length()>862:continue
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
					if can_select(u) and p.distance_to(u.p)<139:hit(g,u,12+g.phase*3,-1)
		incoming.clear()
		surge_at=g.turn+[540,470,420,360][g.phase]

func finale(g):
	# Practice starts with a small force on all four banks.
	for t in g.teams:
		var group=troops_of(t).slice(0,3)
		for i in group.size():
			var u=group[i]
			var dest=-R.VEC[t.id].normalized().rotated((i-1)*0.14)*704
			u.p=g.spot(t.id,g.near_tile(t,g.cell(t.id,dest)))
		send(g,t,group,"boss",Vector2.ZERO)

