@tool
class_name EconomySystem
extends "res://game/domain/systems/match_system.gd"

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

func resource_nodes(t:Dictionary,k:String)->Array:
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
	return closest(t,options,p) if not options.is_empty() else null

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

func price(t:Dictionary,k:String)->Array:
	var state=_owner.get_ref()
	var definition=Content.get_unit_def(str(k))
	if definition!=null:
		var unit_cost:Array=definition.cost.duplicate()
		if t.race==0 and str(k)=="human_knight" and t.landmarks.get("human_knight_order",{}).get("state","")=="completed":unit_cost[0]=maxi(0,int(unit_cost[0])-2)
		if t.race==3 and unit_cost.size()>3 and unit_cost[3]>0:
			unit_cost[0]+=unit_cost[3]
			unit_cost[3]=0
		return unit_cost
	k=state.mechanic_key(k)
	var building=Content.get_building_def(k)
	if building==null and not R.COST.has(k):return []
	var c:Array=building.cost.duplicate() if building!=null else R.COST[k].duplicate()
	var n:int=t.tech[k]+1 if k in R.SKILLS else (t.level if k=="crown" else 1)
	for j in c.size():c[j]*=n
	if t.race==0 and t.landmarks.get("human_ironworks",{}).get("state","")=="completed" and building!=null and k!="hall":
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
	return definition.cost.duplicate()

func army_supply(t:Dictionary)->int:
	var total:=0
	for u in t.people:
		if u.get("locked",false) and u.get("task","")=="train":continue
		if not u.away and not ["worker","lord"].has(u.kind): total+=unit_supply_for(t,u.get("content_id",u.kind))
	for tr in t.trains:
		total+=unit_supply_for(t,str(tr.get("role","sword")))
	return total

func unit_supply(k:String)->int:
	var state=_owner.get_ref()
	var definition=Content.get_unit_def(str(k))
	if definition!=null:return int(definition.supply)
	return int({"sword":1,"bow":1,"spear":1,"monk":1,"mage":2,"raider":1}.get(state.mechanic_key(k),1))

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
	var state=_owner.get_ref()
	var requested:=str(k)
	var definition=Content.get_unit_def(requested)
	k=state.mechanic_key(requested)
	if state.winner>=0:return "战斗已经结束"
	if Content.get_landmark_def(requested)!=null:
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
	if definition!=null or k in R.TROOPS:
		var code=state.production.check_training(t,requested)
		return state.production.training_message(t,requested,code)
	var progression:int=t.age if t.race==0 else t.level
	var building=Content.get_building_def(k)
	if building!=null and progression<building.age:return "需要时代 %d"%building.age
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

func closest(t:Dictionary,list:Array,point:Vector2=Vector2.INF):
	if point==Vector2.INF:point=t.lord.p
	var found=null
	var d=INF
	for u in list:
		var dist=point.distance_squared_to(u.p)
		if dist<d:
			d=dist
			found=u
	return found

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

func find_job(t:Dictionary,u:Dictionary):
	var state=_owner.get_ref()
	if t.race!=3:
		for b in t.buildings:
			if b.build<1.0 and b.builder==0:
				state.construction.assign_builder(t,u,b)
				return
		# Route a real resident with a hammer to the most urgent eligible repair.
		var injured=null
		for b in t.buildings:
			if b.build<1.0 or b.hp>=b.max or b.builder!=0 or state.elapsed-b.last_hit<=4.0:continue
			if injured==null or float(b.hp)/b.max<float(injured.hp)/injured.max:injured=b
		if injured!=null:
			injured.builder=u.id
			u.site=injured
			u.task="mend"
			u.work=0
			state.movement.go(t,u,injured.p)
			return
	u.labor=_pick_work(t,u)
	var k:String=R.WORK[u.labor]
	u.dropoff=null
	if k=="wood":
		var trees=resource_nodes(t,"tree")
		u.site=closest(t,trees,u.p) if not trees.is_empty() else null
		u.dropoff=_nearest_dropoff(t,"wood",u.site.p if u.site!=null else t.base)
	elif k=="mine":
		var ore_nodes=resource_nodes(t,"ore")
		u.site=closest(t,ore_nodes,u.p) if not ore_nodes.is_empty() else null
		u.dropoff=_nearest_dropoff(t,"mine",u.site.p if u.site!=null else t.base)
	elif k=="farm":
		var farms=_finished_buildings(t,"farm")
		u.site=closest(t,farms,u.p) if not farms.is_empty() else null
		u.dropoff=_nearest_dropoff(t,"mill",u.site.p if u.site!=null else t.base)
	else:
		u.site=first(t,"market")
		if state.meadow:u.site=first(t,"market") if first(t,"market") else (t.sources[1] if t.sources.size()>1 else first(t,"hall"))
		if u.site!=null:u.dropoff=first(t,"hall")
	if u.site==null:u.site=t.sources[u.labor] if u.labor<t.sources.size() else first(t,"hall")
	if u.site.has("hp") and u.site.get("hp",0)<=0:
		# Forage at the village edge while the assigned source is in ruins.
		u.site={"p":state.spot(t.id,state.movement.near_tile(t,R.adapt(t.id,Vector2i(-1,4)))),"kind":"forage"}
	u.task="travel"
	state.movement.go(t,u,u.site.p)
	u.work=state.rng.randf_range(1.8,3.0)

func _worker(t:Dictionary,u:Dictionary,dt:float):
	var state=_owner.get_ref()
	if u.locked:return
	if not t.threats.is_empty():
		var threat=closest(t,t.threats,u.p)
		if threat and u.p.distance_to(threat.p)<124 and u.task not in ["escape","safe"]:
			if u.task in ["build","mend"]:u.site.builder=0
			u.task="escape"
			state.movement.go(t,u,first(t,"hall").p)
	if u.task=="safe":
		if not t.threats.is_empty() and u.hold>0:return
		u.task="return" if u.cargo>=0 else "idle"
		u.safe=false
	if u.task=="idle":find_job(t,u)
	if u.repath:
		u.repath=false
		if u.target!=null:
			state.movement.go(t,u,u.target)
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
	var arrived:bool=(u.task in ["build","mend"] and u.site!=null and u.p.distance_to(u.site.p)<=construction_range) or state.movement.walk(u,dt,110.0+5*t.tech.wealth)
	var tool=["axe","pickaxe","knife",""][u.labor]
	if not arrived:
		var anim="run"
		if u.task in ["build","mend"]:anim+="_hammer"
		elif u.task=="return" and u.cargo>=0:anim+="_"+["gold","wood","gold","meat"][u.cargo]
		elif u.task=="travel" and tool!="":anim+="_"+tool
		state.movement.pose(u,anim)
		return
	if u.task=="escape":
		u.hold=4
		u.safe=true
		u.task="safe"
		return
	if u.task in ["mend","build"]:
		state.construction.work_site(t,u,dt)
		return
	if u.task=="travel" or u.task=="labor":
		u.task="labor"
		state.movement.pose(u,"interact_"+tool if tool!="" else "idle")
		u.work-=dt
		if u.work<=0:
			u.cargo=[1,2,3,0][u.labor]
			u.task="return"
			var market=first(t,"market") if u.cargo==0 and not state.meadow else null
			var destination=market if market!=null else (u.dropoff if u.dropoff!=null and u.dropoff.get("hp",0)>0 else first(t,"hall"))
			state.movement.go(t,u,destination.p if destination!=null else first(t,"hall").p)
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
		if t.id==state.viewer:state.emit("gain",u.p+Vector2(0,-50),1.1,"+%d"%yield_amt,res)
		u.cargo=-1
		u.dropoff=null
		u.task="idle"
		state.movement.pose(u,"idle")

func _auto_workers(t:Dictionary,dt:float):
	var state=_owner.get_ref()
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
	var v=state.unit(t,"worker",hall.p+Vector2(state.rng.randf_range(-28,28),state.rng.randf_range(25,48)))
	v.labor=_pick_work(t,v)
	find_job(t,v)
	t.worker_ring=0.0
	t.worker_ring_flash=0.65
	t.worker_timer=8.0
	if t.id==state.viewer:state.notice(("农民" if t.race==0 else "牧兽工")+"自动加入队列",t.id)
