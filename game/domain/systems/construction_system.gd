@tool
class_name ConstructionSystem
extends "res://game/domain/systems/match_system.gd"
const Valley=preload("res://game/domain/world/terrain_map.gd")

func make(t:Model.Team,k:String,c:Vector2i,ready:=false)->Model.Building:
	var state=_owner.get_ref()
	var definition=Content.get_building_def(k)
	if definition==null:definition=Content.get_landmark_def(k)
	var sz=Vector2i(definition.footprint[0],definition.footprint[1])
	var hp=definition.hp
	var b:=Model.Building.new()
	b.kind=k
	b.team=t.id
	b.id=state.new_id()
	b.tile=c
	b.p=state.spot(t.id,c,sz)
	b.hp=hp if ready else int(hp*0.25)
	b.max=hp
	b.build=1.0 if ready else 0.0
	b.charge=state.rng.randf_range(1.4,4.2)
	b.repair=0.0
	b.field=state.rng.randf()
	b.since=state.elapsed
	b.builder=0
	b.cool=0.0
	b.ruin=0.0
	b.last_hit=-10.0
	b.gate=false
	b.open=false
	b.auto_gate=false
	b.passage_until=0.0
	b.rally=null
	state.lookup[b.id]=b
	t.buildings.append(b)
	for x in sz.x:
		for y in sz.y:
			var q=c+Vector2i(x,y)
			t.occupied[q]=b
			if state.meadow:
				var here=state.absolute(t.id,q)
				# A wall is a construction site until a worker finishes it.
				# Other buildings keep their original footprint reservation while
				# under construction so workers can build safely around them.
				state.field.paths.set_solid(here,ready or k!="wall")
				state.occupied_all[here]=b
	if ready:t.count[k]=t.count.get(k,0)+1
	return b

func wall_tiles(a:Vector2i,b:Vector2i)->Array:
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

func wall_accessible(t:Model.Team,tiles:Array)->bool:
	var state=_owner.get_ref()
	if not state.meadow:return true
	var changed=[]
	for c in tiles:
		var q=state.absolute(t.id,c)
		if state.field.paths.open_tile(q):
			state.field.paths.set_solid(q,true)
			changed.append(q)
	var start=state.absolute(t.id,state.cell(t.id,t.people[0].p if not t.people.is_empty() else t.base))
	if not state.field.paths.open_tile(start):
		for d in Valley.DIRS:
			if state.field.paths.open_tile(start+d):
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
			if state.field.paths.open_tile(nxt) and not seen.has(nxt):
				seen[nxt]=true
				queue.append(nxt)
	for u in t.people:
		if u.kind=="worker" and not anchor_reached(u.p,seen):
			for q in changed:state.field.paths.set_solid(q,false)
			return false
	for source in t.sources.slice(0,2):
		if source!=null and not anchor_reached(source.p,seen):
			for q in changed:state.field.paths.set_solid(q,false)
			return false
	for q in changed:state.field.paths.set_solid(q,false)
	return true

func anchor_reached(p:Vector2,seen:Dictionary)->bool:
	var c=Valley.tile(p)
	if seen.has(c):return true
	for d in Valley.DIRS:
		if seen.has(c+d):return true
	return false

func check_wall(t:Model.Team,tiles:Array)->String:
	var state=_owner.get_ref()
	if not state.meadow:return "草地地图才能拖出城墙"
	if tiles.is_empty():return "请选择城墙位置"
	if tiles.size()>32:return "单次最多拖出 32 格城墙"
	var unique={}
	for c in tiles:
		if unique.has(c):return "城墙不能重复占格"
		unique[c]=true
		if not state.ground(t.id,c):return "城墙必须建在陆地上"
		if t.occupied.has(c):return "城墙位置已有建筑或资源"
		var at=state.spot(t.id,c)
		var allowed=at.distance_squared_to(t.base)<pow(690+76*t.level,2)
		for b in t.buildings:
			if b.build>=1 and b.kind in ["wall","guard","beacon","outpost"] and at.distance_squared_to(b.p)<pow(320,2):allowed=true
		for s in state.posts:
			if s.team==t.id and at.distance_to(s.p)<536:allowed=true
		if not allowed:return "超出领地 · 请先占领附近据点"
	if not wall_accessible(t,tiles):return "不能封死主城出口或居民工作区"
	var cost=Content.get_building_def("wall").cost
	for j in cost.size():
		if t.res[j]<cost[j]*tiles.size():return "%s还缺 %d"%[R.RESOURCE[j],cost[j]*tiles.size()-t.res[j]]
	return ""

func accessible(t:Model.Team,c:Vector2i,sz:Vector2i)->bool:
	var state=_owner.get_ref()
	# Flood-fill before placing. Never trap a worker or seal off an industry.
	var free={}
	for x in range(-10,10):
		for y in range(-6,6):
			var v=Vector2i(x,y)
			if state.movement.walkable(t,v) and not Rect2i(c,sz).has_point(v): free[v]=true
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
				if state.movement.walkable(t,p) and not rect.has_point(p):
					door=true
					break
			if door:break
		if not door:return false
	return true

func check_site(t:Model.Team,k:String,c:Vector2i,paths:=true)->String:
	var state=_owner.get_ref()
	var sz=R.area(k)
	var centre=state.spot(t.id,c,sz)
	if k=="wood" and state.economy.resource_nodes(t,"tree").all(func(node):return node.p.distance_to(centre)>300.0):return "伐木场必须建在树林附近"
	if k=="mine" and state.economy.resource_nodes(t,"ore").all(func(node):return node.p.distance_to(centre)>300.0):return "矿场必须建在矿石附近"
	return site(t,k,c,paths)

func build(t:Model.Team,k:String,c:Vector2i)->String:
	var state=_owner.get_ref()
	var err=state.economy.can(t,k)
	if err=="":err=check_site(t,k,c)
	if err!="":return err
	state.economy.spend(t,k)
	var b=make(t,k,c)
	state.movement.rebuild_paths(t)
	if state.meadow:
		for side in state.teams:
			if side.id!=t.id:state.movement.reroute(side,b)
	state.emit("dust",b.p,0.42)
	if t.id==state.viewer:state.audio("build")
	# Elves grow a planted tree building through three visible stages. Undead
	# buildings rise from the dead veil through an interruptible underground
	# channel. Neither path consumes a worker, and both are deterministic.
	if t.race==1 and k in ["wood","farm","school"]:
		var job:=Model.Construction.new()
		job.b=b
		job.remain=12.0
		job.stage=1
		t.tree_queue.append(job)
		return ""
	if t.race==3:
		var job:=Model.Construction.new()
		job.b=b
		job.remain=9.0
		t.underground_queue.append(job)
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
	if builder!=null:assign_builder(t,builder,b)
	return ""

func build_wall(t:Model.Team,tiles:Array)->String:
	var state=_owner.get_ref()
	var err=check_wall(t,tiles)
	if err!="":return err
	var cost=Content.get_building_def("wall").cost
	for j in cost.size():t.res[j]-=cost[j]*tiles.size()
	for c in tiles:
		var b=make(t,"wall",c,false)
		b.wall_axis=Vector2i(1,0) if tiles.size()<2 else Vector2i(signi(tiles[-1].x-tiles[0].x),signi(tiles[-1].y-tiles[0].y))
		if t.race==3:
			# Undead foundations are raised through the underground channel. No
			# worker is assigned, including for compatibility wall commands.
			var job:=Model.Construction.new()
			job.b=b
			job.remain=9.0
			t.underground_queue.append(job)
	# Place all sites first, then assign available farmers. This makes a
	# dragged wall read as one construction job while preserving per-tile
	# progress and deterministic LAN simulation.
	state.movement.rebuild_paths(t)
	if t.race!=3:
		for u in t.people:
			if u.kind=="worker" and u.task not in ["build","return","escape","train","mend","safe"]:
				state.economy.find_job(t,u)
	for side in state.teams:
		if side.id!=t.id:state.movement.rebuild_paths(side)
	state.emit("dust",state.spot(t.id,tiles[0]),0.42)
	if t.id==state.viewer:state.audio("build")
	return ""

func make_gate(t:Model.Team,b:Model.Building)->String:
	var state=_owner.get_ref()
	if not state.meadow:return "草地地图才能建造城门"
	if b==null or b.kind!="wall" or b.team!=t.id:return "请选择己方城墙"
	# A foundation can be converted while the farmer is still building it.
	# This mirrors the wall workflow in Age of Empires IV: the selected tile
	# keeps its construction job, then finishes as the chosen gate piece.
	if b.gate:return "这格已经是城门"
	var gate_cost=[0,2,1,0]
	for j in gate_cost.size():
		if t.res[j]<gate_cost[j]:return "%s还缺 %d"%[R.RESOURCE[j],gate_cost[j]-t.res[j]]
	for j in gate_cost.size():t.res[j]-=gate_cost[j]
	b.gate=true
	b.open=true
	b.auto_gate=true
	b.passage_until=state.elapsed+2.0
	state.field.paths.set_solid(state.absolute(t.id,b.tile),false)
	state.movement.rebuild_paths(t)
	state.emit("ring",b.p,0.7,"",t.id)
	return ""

func toggle_gate(t:Model.Team,b:Model.Building):
	var state=_owner.get_ref()
	if not state.meadow or b==null or not b.gate:return
	b.open=not b.open
	if b.open:
		b.passage_until=state.elapsed+2.4 if b.auto_gate else 0.0
	else:
		b.auto_gate=false
		b.passage_until=0.0
	state.field.paths.set_solid(state.absolute(t.id,b.tile),not b.open)
	state.movement.rebuild_paths(t)
	state.notice("城门已"+("开启" if b.open else "关闭"),t.id)

func toggle_gate_auto(t:Model.Team,b:Model.Building):
	var state=_owner.get_ref()
	if not state.meadow or b==null or not b.gate:return
	b.auto_gate=not b.auto_gate
	if b.auto_gate:
		if not b.open:
			b.open=true
			state.field.paths.set_solid(state.absolute(t.id,b.tile),false)
			state.movement.rebuild_paths(t)
		b.passage_until=state.elapsed+2.4
	else:b.passage_until=0.0
	state.notice("城门自动开门" if b.auto_gate else "城门自动开门已关闭",t.id)

func landmark_site(t:Model.Team,id:String)->Vector2i:
	var state=_owner.get_ref()
	var choices=[]
	for xx in range(-7,9):
		for yy in range(-5,5):
			var c=R.adapt(t.id,Vector2i(xx,yy),R.area(id))
			if check_site(t,id,c,false)!="":continue
			choices.append([state.spot(t.id,c,R.area(id)).distance_to(t.base),c])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	return choices[0][1] if not choices.is_empty() else Vector2i(999,999)

func build_landmark(t:Model.Team,id:String,c:Vector2i)->String:
	var state=_owner.get_ref()
	var definition=Content.get_landmark_def(id)
	if definition==null:return "未知地标"
	var err=state.economy.can(t,id)
	if err!="":return err
	err=check_site(t,id,c)
	if err!="":return err
	var target_age:=int(definition.age)
	var age_key:=str(target_age)
	var cost=state.economy.landmark_price(id)
	for i in cost.size():
		t.res[i]-=cost[i]
	var b=make(t,id,c,false)
	t.landmark_choice[age_key]=id
	var progress_job:=Model.Landmark.new()
	progress_job.id=id
	progress_job.state="constructing"
	progress_job.remain=5.5
	progress_job.building_id=b.id
	progress_job.tile=c
	t.landmarks[id]=progress_job
	t.landmark_build=id
	state.movement.rebuild_paths(t)
	if t.race==1:
		# Elven landmarks grow through the same autonomous nature channel as
		# their living buildings because this race has no worker units.
		var job:=Model.Construction.new()
		job.b=b
		job.remain=5.5
		job.stage=1
		t.tree_queue.append(job)
		return ""
	if t.race==3:
		# Landmarks follow the undead self-construction rule as well. The
		# foundation is raised by the underground queue and never reserves a
		# human worker.
		var job:=Model.Construction.new()
		job.b=b
		job.remain=9.0
		t.underground_queue.append(job)
		return ""
	var builder=null
	var least=INF
	for u in t.people:
		if u.kind!="worker" or u.task in ["build","return","escape","train","mend","safe"]:continue
		var dist=u.p.distance_squared_to(b.p)
		if dist<least:
			builder=u
			least=dist
	if builder!=null:assign_builder(t,builder,b)
	if state.meadow:
		for side in state.teams:
			if side.id!=t.id:state.movement.reroute(side,b)
	state.emit("dust",b.p,0.42)
	if t.id==state.viewer:state.audio("build")
	return ""

func start_landmark(t:Model.Team,id:String,target=null)->String:
	var c:Vector2i
	if target==null:
		c=landmark_site(t,id)
	else:
		c=target if target is Vector2i else Vector2i(target)
	if c==Vector2i(999,999):return "没有可用的地标地基"
	return build_landmark(t,id,c)

func advance_landmark(t:Model.Team,dt:float):
	var state=_owner.get_ref()
	if t.landmark_build==null:return
	var id:String=t.landmark_build
	var progress=t.landmarks.get(id,null)
	if progress==null:
		t.landmark_build=null
		return
	var building=null
	var building_id=int(progress.building_id)
	for candidate in t.buildings:
		if int(candidate.id)==building_id:
			building=candidate
			break
	if building==null or building.hp<=0:
		t.landmark_build=null
		t.landmark_choice.erase(str(Content.get_landmark_def(id).age))
		t.landmarks.erase(id)
		return
	progress.remain=maxf(0.0,float(progress.remain)-dt)
	if building.build<1.0:return
	progress.state="completed"
	var completed_age:=int(Content.get_landmark_def(id).age)
	t.age=completed_age
	# Legacy races use `level` for building and unit gates. Their landmark
	# choice advances that shared progression value just like human `age`.
	if t.race!=0:t.level=maxi(t.level,completed_age)
	t.landmark_build=null
	t.landmarks[id]=progress
	if t.id==state.viewer:state.notice(R.NAME.get(id,id)+"完成 · "+R.RACE_NAMES[t.race]+"进入时代 "+str(t.age),t.id)

func assign_builder(t:Model.Team,u:Model.Unit,b:Model.Building):
	var state=_owner.get_ref()
	u.site=b
	b.builder=u.id
	u.task="build"
	u.work=0.0
	state.movement.go(t,u,b.p)

func special_buildings(t:Model.Team,dt:float):
	var state=_owner.get_ref()
	# A tree seedling has three stages. Progress remains visible to the
	# renderer and a destroyed seedling is removed without refunding resources.
	for item in t.tree_queue.duplicate():
		var b=item.b
		if b==null or b.hp<=0:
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
		state.emit("ring",b.p,0.9,"",t.id)
		if t.id==state.viewer:state.notice("树苗已成长为 "+R.NAME.get(b.kind,b.kind),t.id)
	# Undead channels can be interrupted by destroying the foundation. The
	# unfinished building stays in place until the channel ends.
	for item in t.underground_queue.duplicate():
		var b=item.b
		if b==null or b.hp<=0:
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
		state.emit("ring",b.p,0.9,"",t.id)
		if t.id==state.viewer:state.notice("地下召唤完成 · "+R.NAME.get(b.kind,b.kind),t.id)

func work_site(t:Model.Team,u:Model.Unit,dt:float):
	var state=_owner.get_ref()
	if u.task=="mend":
		var b=u.site
		state.movement.pose(u,"interact_hammer")
		u.work-=dt
		if u.work<=0 and b.hp>0 and state.elapsed-b.last_hit>=3:
			b.hp=mini(b.max,b.hp+12)
			u.work=0.75
			state.emit("dust",u.p-Vector2(0,22),0.35)
		if b.hp<=0 or b.hp>=b.max or state.elapsed-b.last_hit<3:
			b.builder=0
			u.task="idle"
		return
	if u.task=="build":
		var b=u.site
		if b.hp<=0 or b.build>=1:
			u.task="idle"
			return
		state.movement.pose(u,"interact_hammer")
		var before:int=int(b.build*10)
		var step=dt/(2.7 if b.kind=="wall" else 5.5)
		b.build=minf(b.build+step,1.0)
		if int(b.build*10)>before:
			state.emit("dust",b.p+Vector2(state.rng.randf_range(-24,24),7),0.38)
			b.hp=mini(b.max,b.hp+int(b.max*0.075))
		if b.build>=1.0:
			b.builder=0
			b.hp=b.max
			if b.kind=="wall":
				# A gate remains a passage after its masonry completes.  A plain
				# wall becomes solid at the end of construction.
				state.field.paths.set_solid(state.absolute(t.id,b.tile),not b.gate or not b.open)
				state.movement.rebuild_paths(t)
				for side in state.teams:
					if side.id!=t.id:state.movement.rebuild_paths(side)
			t.count[b.kind]=state.economy.count(t,b.kind)+1
			t.jobs_done+=1
			u.task="idle"
			if t.id==state.viewer:
				state.notice(R.NAME[b.kind]+" 已落成",state.viewer)
				state.audio("finish")
			state.emit("ring",b.p,0.8,"",t.id)
		return

func update_gates(t:Model.Team):
	var state=_owner.get_ref()
	for b in t.buildings:
		if b.kind!="wall" or not b.gate or not b.auto_gate:continue
		if b.open and b.passage_until>0.0 and state.elapsed>=b.passage_until:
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
				b.passage_until=state.elapsed+0.75
			else:
				b.open=false
				b.passage_until=0.0
				state.field.paths.set_solid(state.absolute(t.id,b.tile),true)
				state.movement.rebuild_paths(t)

func site(t:Model.Team,k:String,c:Vector2i,paths:bool)->String:
	var g=_owner.get_ref()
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
			if not map.paths.open_tile(v):return "这里已有建筑或障碍"
	if not paths:return ""
	# Verify access to every face around the new footprint, without a map-wide flood.
	var area=Rect2i(root,size)
	var rim=area.grow(1)
	var perimeter=[]
	for x in range(rim.position.x,rim.end.x):
		for y in range(rim.position.y,rim.end.y):
			var p=Vector2i(x,y)
			if not area.has_point(p) and map.paths.open_tile(p):perimeter.append(p)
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
			if not area.has_point(p) and bounds.has_point(p) and not visited.has(p) and map.paths.open_tile(p):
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
				if not area.has_point(q) and map.paths.open_tile(q):access=true
		if not access:return "请保留相邻建筑的出入口"
	return ""
