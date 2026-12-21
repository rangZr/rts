@tool
class_name AbilitySystem
extends "res://game/domain/systems/match_system.gd"

func hero_xp(t:Model.Team,amount:int):
	var state=_owner.get_ref()
	if amount<=0:return
	t.hero_xp+=amount
	while t.hero_level<5 and t.hero_xp>=t.hero_level*100:
		t.hero_xp-=t.hero_level*100
		t.hero_level+=1
		t.lord.max=roundi(t.lord.max*1.08)
		t.lord.hp=t.lord.max
		if t.id==state.viewer:state.notice("领主升至 %d 级"%t.hero_level,t.id)

func hero_cast(t:Model.Team,slot:int)->String:
	var state=_owner.get_ref()
	if slot<1 or slot>3:return "无效领主技能"
	if t.lord.away:return "领主正在休养"
	var key="hero"+str(slot)
	var hero=Content.hero_for(t.race)
	var ability=Content.get_ability_def(hero.abilities[slot-1])
	if t.hero_cool.get(key,0.0)>0.0:return "技能冷却还剩 %.1f 秒"%t.hero_cool[key]
	if slot==3 and t.hero_level<5:return "终极技能需要领主 5 级"
	if t.mana<ability.cost:return "法力不足"
	t.mana-=ability.cost
	t.hero_cool[key]=float(ability.cooldown)
	match slot:
		1:
			t.hero_boost=ability.duration
			state.notice("鼓舞 · 部队伤害提升",t.id)
		2:
			t.hero_shield=ability.duration
			state.notice("圣盾 · 领主附近部队获得保护",t.id)
		3:
			t.hero_boost=ability.duration
			for u in t.people:
				if u.kind in R.TROOPS and state.combat.can_select(u):u.cool=0.0
			state.notice("王者命令 · 部队立即整备",t.id)
	state.emit("ring",t.lord.p,1.0,"",t.id)
	return ""

func tower(t:Model.Team):
	var state=_owner.get_ref()
	var available=[]
	for b in t.buildings:
		if b.kind=="bolt" and b.build>=1 and b.hp>0:available.append(b)
	return state.economy.closest(t,available,CENTER)

func flight_time(p:Vector2)->float:
	return maxf(0.25,p.distance_to(CENTER)/615.0)

func power(t:Model.Team,k:String)->int:
	var state=_owner.get_ref()
	var spell_level:int=t.tech.human_royalty if t.race==0 else t.tech.arcana
	var arc:float=1.0+spell_level*0.20
	arc*=Content.equipment_value(t.items,"spell_power",1.0)
	var ability=Content.get_ability_def(k)
	if k=="thunder":return roundi((ability.power+min(ability.max_sites,state.economy.count(t,"bolt"))*ability.power_per_site)*arc)
	if k=="meteor":return roundi((ability.power+min(ability.max_sites,state.economy.count(t,"school"))*ability.power_per_site)*arc)
	if k=="verdict":return maxi(1,roundi(state.full*ability.damage_fraction))
	return 0

func travel(t:Model.Team,k:String)->float:
	if k in ["meteor","verdict"]:return Content.get_ability_def(k).travel_time
	var b=tower(t)
	return flight_time(b.p-Vector2(0,124)) if b!=null else 0.0

func cast(t:Model.Team,k:String):
	var state=_owner.get_ref()
	var source=tower(t) if k=="thunder" else state.economy.first(t,"hall")
	var ability=Content.get_ability_def(k)
	var wait=ability.cast_time
	t.mana-=float(ability.cost)
	t.cool[k]=float(ability.cooldown)
	var speed=travel(t,k)
	var cast_job:=Model.Cast.new()
	cast_job.kind=k
	cast_job.origin=source
	cast_job.team=t.id
	cast_job.time=wait
	cast_job.total=wait
	cast_job.travel=speed
	cast_job.power=power(t,k)
	cast_job.end=state.elapsed+wait+ceili(speed/R.STEP)*R.STEP
	t.cast=cast_job
	if t.id==state.viewer or state.phase==3:state.audio("charge")

func interrupt(t:Model.Team):
	var state=_owner.get_ref()
	if t.cast==null:return
	var kind=t.cast.kind
	t.cool[kind]=30.0 if kind=="verdict" else minf(6.0,t.cool[kind])
	if kind=="meteor":t.mana=minf(100,t.mana+35)
	if kind=="verdict":t.mana=minf(100,t.mana+40)
	state.emit("burst",t.cast.origin.p-Vector2(0,86),0.6)
	t.cast=null
	state.notice(R.LORDS[t.id]+"的"+R.NAME[kind]+"被打断",t.id)
