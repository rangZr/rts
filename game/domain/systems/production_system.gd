@tool
class_name ProductionSystem
extends "res://game/domain/systems/match_system.gd"

func roster_for_building(t:Model.Team,building_kind:String)->Array:
	return Content.roster(t.race,building_kind)

func train(t:Model.Team,dt:float):
	var state=_owner.get_ref()
	# Drain paid production orders into the correct building type. Camp and
	# school slots are independent, while the shared queue preserves click
	# order. Civilian workers stay civilians during the whole process.
	var started:=true
	while started and not t.train_queue.is_empty():
		started=false
		var queued:Model.Training=t.train_queue[0]
		var train_def=Content.get_unit_def(str(queued.role))
		var required_building=training_site(queued.role)
		var building=null
		for candidate in t.buildings:
			if candidate.kind!=required_building or candidate.build<1:continue
			var busy=false
			for tr in t.trains:
				if tr.building_id==candidate.id:
					busy=true
					break
			if not busy:
				building=candidate
				break
		if building==null:break
		var active_job:=Model.Training.new()
		active_job.role=queued.role
		active_job.content_id=queued.content_id
		active_job.remain=float(train_def.train_time if train_def!=null else 4.0)
		active_job.building_id=building.id
		active_job.summon=queued.summon
		t.trains.append(active_job)
		t.train_queue.pop_front()
		started=true
	for tr in t.trains.duplicate():
		var building=null
		for candidate in t.buildings:
			if candidate.id==tr.building_id:
				building=candidate
				break
		if building==null or building.hp<=0 or building.build<1.0:
			t.trains.erase(tr)
			continue
		tr.remain-=dt
		if tr.remain>0:continue
		var muster=building.rally
		var u=state.spawn.unit(t,str(tr.content_id),building.p)
		u.task="patrol"
		t.trains.erase(tr)
		state.movement.assign_formation(t)
		if muster!=null:state.movement.send(t,[u],"march",muster)
		state.emit("ring",u.p,0.6,"",t.id)
		if t.id==state.viewer:
			state.notice(state.spawn.unit_label(t,tr.role)+" 已编入守军",state.viewer)
			state.audio("finish")

func cancel_training(t:Model.Team,index:int)->String:
	var state=_owner.get_ref()
	# The visible queue is ordered with active camp jobs first, followed by
	# paid orders waiting for an available camp. Cancelling either entry removes
	# the reservation and refunds its quoted production cost in full.
	if index<0:return "无效的训练队列项"
	var role:String=""
	if index<t.trains.size():
		var active:Model.Training=t.trains[index]
		role=str(active.role)
		t.trains.remove_at(index)
	else:
		var queued_index:int=index-t.trains.size()
		if queued_index<0 or queued_index>=t.train_queue.size():return "训练队列项已失效"
		var queued:Model.Training=t.train_queue[queued_index]
		role=str(queued.role)
		t.train_queue.remove_at(queued_index)
	var refund:Array=state.economy.price(t,role)
	for j in refund.size():t.res[j]+=refund[j]
	if t.id==state.viewer:
		state.notice("已取消训练 · "+state.spawn.unit_label(t,role),t.id)
		state.audio("coin")
	return ""

func enqueue_research(t:Model.Team,k:String)->String:
	var state=_owner.get_ref()
	var requested:=str(k)
	if requested in R.SKILLS and t.race==0:return "人类使用 V2 科技线"
	if requested in ["human_engineering","human_military_discipline","human_royalty"] and t.race!=0:return "只有人类可以研究 V2 科技"
	if requested=="final_verdict":
		var final_reason=state.economy.can(t,"final_verdict")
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
		if str(item.line)==key:next_level=maxi(next_level,int(item.level)+1)
	if t.research!=null and str(t.research.line)==key:
		next_level=maxi(next_level,int(t.research.level)+1)
	if next_level>max_level:return "已经升至顶级"
	var definition=Content.get_tech_def(requested)
	var bill:Array
	var duration:float
	if definition!=null and not definition.classic:
		var base:Array=definition.base_cost.duplicate()
		bill=[]
		for value in base:bill.append(int(value)*next_level if requested!="final_verdict" else int(value))
		var times:Array=definition.research_time
		duration=float(times[mini(next_level-1,times.size()-1)])
	else:
		bill=state.economy.price(t,key)
		duration=25.0+15.0*(next_level-1)
	for j in bill.size():
		if t.res[j]<bill[j]:return "%s还缺 %d"%[R.RESOURCE[j],bill[j]-t.res[j]]
	for j in bill.size():t.res[j]-=bill[j]
	var entry:=Model.Research.new()
	entry.line=key
	entry.id=requested
	entry.level=next_level
	entry.remain=duration
	entry.total=duration
	if t.research==null:t.research=entry
	else:t.research_queue.append(entry)
	if t.id==state.viewer:state.notice(str(definition.name if definition!=null else R.NAME.get(key,key))+"已入队 · %.0f 秒"%duration,t.id)
	var hall=state.economy.first(t,"hall")
	if hall!=null:state.emit("ring",hall.p,0.8,"",t.id)
	return ""

func advance_research(t:Model.Team,dt:float):
	var state=_owner.get_ref()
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
	if t.id==state.viewer:state.notice(R.NAME.get(line,line)+" · 等级 %d 完成"%level,t.id)
	state.emit("ring",state.economy.first(t,"hall").p,0.8,"",t.id)
	t.research=null
	if not t.research_queue.is_empty():t.research=t.research_queue.pop_front()

func check_training(t:Model.Team,id:String)->StringName:
	var state=_owner.get_ref()
	var unit=Content.get_unit_def(id)
	var key=state.spawn.mechanic_key(id)
	var era:int=t.age if t.race==0 else t.level
	if t.cool.get(key,0.0)>0:return &"cooldown"
	if unit!=null:
		if unit.race!=t.race:return &"wrong_race"
		if era<unit.age:return &"age_required"
		if state.economy.count(t,unit.required_building)<=0:return &"building_required"
		for extra in unit.extra_buildings:
			if state.economy.count(t,extra)<=0:return &"building_required"
	if era<R.TROOP_LEVEL.get(key,1):return &"age_required"
	if state.economy.count(t,training_site(id))<=0:return &"building_required"
	if not state.economy.has_room_for(t,id):return &"insufficient_supply"
	if t.trains.size()+t.train_queue.size()>=8:return &"queue_full"
	var bill=state.economy.price(t,id)
	for j in bill.size():
		if t.res[j]<bill[j]:return &"insufficient_resources"
	return &"ok"

func training_site(id:String)->String:
	var unit=Content.get_unit_def(id)
	if unit!=null:return unit.required_building
	return "school" if id in ["monk","mage"] else "camp"

func training_message(t:Model.Team,id:String,code:StringName)->String:
	var state=_owner.get_ref()
	var unit=Content.get_unit_def(id)
	var key=state.spawn.mechanic_key(id)
	match code:
		&"cooldown":return "冷却还剩 %.1f 秒"%t.cool[key]
		&"wrong_race":return "该单位不属于当前种族"
		&"age_required":return "需要时代 %d"%(unit.age if unit!=null else R.TROOP_LEVEL[key])
		&"building_required":return "需要"+Content.get_building_def(training_site(id)).name
		&"insufficient_supply":return "供给不足，请先建造民居或提高大厅等级"
		&"queue_full":return "训练队列已满"
		&"insufficient_resources":
			var bill=state.economy.price(t,id)
			for j in bill.size():
				if t.res[j]<bill[j]:return "%s还缺 %d"%[R.RESOURCE[j],bill[j]-t.res[j]]
	return ""

func enqueue(team:Model.Team,id:String,quote:String):
	var state=_owner.get_ref()
	state.economy.spend(team,quote)
	var waiting_job:=Model.Training.new()
	waiting_job.role=quote
	waiting_job.content_id=id
	waiting_job.summon=team.race in [1,3]
	team.train_queue.append(waiting_job)
	train(team,0.0)
	if team.id==state.viewer:
		state.notice(state.spawn.unit_label(team,quote)+"已加入训练队列",team.id)
		state.audio("coin")
