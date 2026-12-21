@tool
class_name OrdersSystem
extends "res://game/domain/systems/match_system.gd"

func execute(order):
	var state=_owner.get_ref()
	var t=state.teams[order.player_slot]
	var k=String(order.command_id)
	var p=order.payload
	var x=int(p.get("x",0))
	var y=int(p.get("y",0))
	var reason=""
	var code: StringName=&"unavailable"
	match p.category:
		"training":
			var quote=p.get("quote_key",k)
			code=state.production.check_training(t,quote)
			if code!=&"ok":
				return order.result(code,state.production.training_message(t,quote,code))
			state.production.enqueue(t,k,quote)
		"building":
			reason=state.construction.build(t,k,Vector2i(x,y))
			code=&"cannot_build"
		"landmark":
			reason=resolve_action(t,k,null if p.get("auto_site",false) else Vector2i(x,y))
			code=&"landmark_unavailable"
		"wall":
			var cells=p.ids
			reason=state.construction.build_wall(t,state.construction.wall_tiles(Vector2i(cells[0],cells[1]),Vector2i(cells[2],cells[3])))
			code=&"invalid_wall"
		"squad":
			reason=state.movement.receive(t,k,p.ids,x,y)
			code=&"invalid_target"
		_:
			reason=execute_action(t,k,x,y)
			if k=="cancel_train":code=&"invalid_queue_index"
			if k=="recruit":code=&"retired_command"
	return order.result() if reason=="" else order.result(code,reason)

func execute_action(t:Model.Team,k:String,x:int,y:int)->String:
	var state=_owner.get_ref()
	match k:
		"move":state.riding[t.id]=Vector2(clampi(x,-1,1),clampi(y,-1,1))
		"go":
			if not state.movement.direct(t,Vector2(x,y)):return "领主可在自己的岛上骑行"
		"party":t.party=clampi(t.party+clampi(x,-1,1),1,5)
		"rally":return resolve_action(t,k,Vector2(x,y))
		"cancel_train":return state.production.cancel_training(t,x)
		"hero1","hero2","hero3":return state.ability.hero_cast(t,int(k.right(1)))
		"gate","gate_toggle","gate_auto":
			var wall=state.lookup.get(x)
			if wall==null or wall.team!=t.id or wall.kind!="wall":return "先选中己方城墙"
			if k=="gate":return state.construction.make_gate(t,wall)
			if not wall.gate:return "先选中己方城门"
			if k=="gate_toggle":state.construction.toggle_gate(t,wall)
			else:state.construction.toggle_gate_auto(t,wall)
		"worker_auto_toggle","focus_next":
			if t.race not in [0,2]:return "当前种族不适用"
			if k=="worker_auto_toggle":
				t.worker_auto=not t.worker_auto
				state.notice("自动劳动力"+("已开启" if t.worker_auto else "已关闭"),t.id)
			else:
				var focuses=["balanced","gold","wood","ore","food"]
				t.labor_focus=focuses[(focuses.find(t.labor_focus)+1)%focuses.size()]
				state.notice("劳动力焦点 · "+t.labor_focus,t.id)
		_:return resolve_action(t,k)
	return ""

func resolve_action(t:Model.Team,k:String,target=null)->String:
	var state=_owner.get_ref()
	var requested:=str(k)
	var definition=Content.get_unit_def(requested)
	k=state.spawn.mechanic_key(requested)
	var err=state.economy.can(t,requested)
	if err!="":return err
	var cost=state.economy.price(t,requested)
	if k=="recruit":
		if target==null:target=state.economy.closest(t,t.wanderers)
		if target==null or not t.wanderers.has(target):return "没有可招募的流民"
		t.recruit=target
		state.movement.go(t,t.lord,target.p)
	elif k=="rally":
		if target==null:target=t.lord.p
		if not state.ground(t.id,state.cell(t.id,target)):return "请在陆地插旗"
		t.flag=state.spot(t.id,state.movement.near_tile(t,state.cell(t.id,target)))
		t.flagged=true
		state.movement.assign_formation(t)
		state.emit("ring",t.flag,0.75,"",t.id)
	elif k in R.SKILLS or k in ["human_engineering","human_military_discipline","human_royalty","final_verdict"]:
		return state.production.enqueue_research(t,k)
	elif k=="crown":
		t.level+=1
		var b=state.economy.first(t,"hall")
		b.max+=200
		b.hp=b.max
		state.emit("ring",b.p,0.8,"",t.id)
	elif k=="trade":t.res[0]+=10
	elif k=="repair":
		var b=state.economy.injured(t)
		b.hp=mini(b.hp+115,b.max)
		state.emit("heal",b.p,0.8,"",t.id)
	elif k in ["thunder","meteor","verdict"]:state.ability.cast(t,k)
	elif Content.get_landmark_def(k)!=null:return state.construction.start_landmark(t,k,target)
	elif k=="soulmist":
		t.soul-=30
		t.cool["soulmist"]=30.0
		var mist:=Model.Mist.new()
		mist.p=t.lord.p
		mist.remain=16.0
		mist.cool=0.0
		t.mist_fields.append(mist)
		state.emit("ring",t.lord.p,1.4,"",t.id)
		state.notice("魂雾术 · 召唤迷雾展开",t.id)
	else:return "尚未学会"
	# Charge the price quoted before the level changes.
	for j in cost.size():t.res[j]-=cost[j]
	if t.id==state.viewer:state.audio("coin" if k in R.TROOPS+["recruit","trade"] else "select")
	return ""
