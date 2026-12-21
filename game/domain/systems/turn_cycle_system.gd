@tool
class_name TurnCycleSystem
extends "res://game/domain/systems/match_system.gd"

func kingdom(t:Model.Team,dt:float):
	var state=_owner.get_ref()
	state.economy.auto_workers(t,dt)
	state.construction.advance_landmark(t,dt)
	state.combat.age_corpses(t,dt)
	for mist in t.mist_fields.duplicate():
		mist.remain-=dt
		mist.cool=maxf(0.0,mist.cool-dt)
		if mist.remain<=0:t.mist_fields.erase(mist)
	state.construction.update_gates(t)
	for k in t.cool.keys():t.cool[k]=0.0 if t.cool[k]<=dt+0.0001 else t.cool[k]-dt
	for k in t.hero_cool.keys():t.hero_cool[k]=0.0 if t.hero_cool[k]<=dt+0.0001 else t.hero_cool[k]-dt
	state.production.advance_research(t,dt)
	t.hero_boost=maxf(0.0,t.hero_boost-dt)
	t.hero_shield=maxf(0.0,t.hero_shield-dt)
	var spell_level:float=t.tech.human_royalty if t.race==0 else t.tech.arcana
	t.mana=minf(100.0,t.mana+dt*(0.55+state.economy.count(t,"school")*0.42+spell_level*0.28))
	t.minion_time-=dt
	# Free wanderers were removed from the opening and are no longer spawned.
	if state.turn%240==0:
		state.economy.credit_taxed_gold(t,t.level+1)
	state.combat.structures(t,dt)
	state.construction.special_buildings(t,dt)
	state.production.train(t,dt)
	state.combat.maintain(t,dt)
	for u in t.people.duplicate():
		if u.away:continue
		u.anim_time+=dt
		u.hold-=dt
		u.next-=dt
		u.cool-=dt
		u.hurt-=dt
		if u.kind=="lord":state.movement.lord(t,u,dt)
		elif u.kind=="worker":state.economy.worker(t,u,dt)
		else:state.movement.move(t,u,dt)
	if not state.is_player(t.id) and state.ai.order.is_valid():
		state.ai.decide(t,dt)
		if state.meadow:state.ai.plan(t,dt)
