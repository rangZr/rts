@tool
class_name AISystem
extends "res://game/domain/systems/match_system.gd"

func _ai_build(t:Dictionary,k:String)->bool:
	var state=_owner.get_ref()
	if state.economy.can(t,k)!="":return false
	var chosen=Vector2i(100,100)
	var choices=[]
	for xx in range(-7,9):
		for yy in range(-5,5):
			var c=R.adapt(t.id,Vector2i(xx,yy),R.area(k))
			var p=state.spot(t.id,c,R.area(k))
			var rank=p.length() if k in ["bolt","guard"] else p.distance_to(t.base)
			if state.construction.check_site(t,k,c,false)!="":continue
			choices.append([rank+state.rng.randf_range(-10,35),c])
	choices.sort_custom(func(a,b):return a[0]<b[0])
	for opt in choices.slice(0,8):
		chosen=opt[1]
		if state.session.ai_order(t.id,k,chosen.x,chosen.y).ok:return true
	return false

func _ai(t:Dictionary,dt:float):
	var state=_owner.get_ref()
	t.ai_timer-=dt
	if t.ai_timer>0:return
	var idx:int=t.id
	t.ai_timer=state.rng.randf_range(2.6,5.6) if state.phase<3 else state.rng.randf_range(0.5,1.35)
	var goal=["bolt","guard","market","school","wood","mine","house","beacon","bolt","guard"]
	# Land-only phase. Sea logistics are intentionally unavailable.
	if state.economy.count(t,"camp")==0:goal.push_front("camp")
	if state.economy.count(t,"farm")==0:goal.push_front("farm")
	var j:int=0
	var total={}
	for b in t.buildings:total[b.kind]=total.get(b.kind,0)+1
	if (state.phase<3 or state.mode==1) and t.villagers>=3:
		for k in goal:
			j+=1
			var wanted=2 if j>goal.size()-2 else 1
			if total.get(k,0)>=wanted:continue
			if _ai_build(t,k):break
	if t.army<(10 if state.meadow else 5) and t.villagers>3 and (state.phase<3 or state.mode==1):
		var type="bow" if idx==2 else ("raider" if idx==1 else "mage")
		if not state.session.ai_order(t.id,type).ok:state.session.ai_order(t.id,"sword")
	if state.elapsed>48 and state.phase<3:
		if t.race==0:
			if t.age<2 and t.landmark_build==null:state.session.ai_order(t.id,"human_ironworks" if idx%2==0 else "human_knight_order")
			elif t.age<3 and t.landmark_build==null:state.session.ai_order(t.id,"human_royal_court" if idx%2==0 else "human_cathedral")
			var human_branch=["human_engineering","human_military_discipline","human_royalty"][idx%3]
			if t.tech.get(human_branch,0)<3:state.session.ai_order(t.id,human_branch)
		else:
			var race_landmarks:Array=R.RACE_LANDMARK_KEYS[t.race]
			if t.level<2 and t.landmark_build==null:state.session.ai_order(t.id,race_landmarks[idx%2])
			elif t.level<3 and t.landmark_build==null:state.session.ai_order(t.id,race_landmarks[2+idx%2])
			var branch=["wealth","navy","wealth","arcana"][idx]
			if t.tech[branch]<3:state.session.ai_order(t.id,branch)
			elif t.level<3:state.session.ai_order(t.id,"crown")
			elif t.tech.arcana<3:state.session.ai_order(t.id,"arcana")
	if t.cast==null:
		var confidence=0.7 if state.phase==3 else 0.48
		if state.mode==2 and state.elapsed<2+t.id:return
		if state.rng.randf()<confidence or state.boss<300:
			var spell="meteor" if (state.rng.randf()<0.45 or idx==3) else "thunder"
			if not state.session.ai_order(t.id,spell).ok:state.session.ai_order(t.id,"meteor" if spell=="thunder" else "thunder")

func plan(t:Dictionary,dt:float):
	var g=_owner.get_ref()
	var free=[]
	var living=g.combat.troops_of(t)
	var home=0
	for u in living:
		if u.cmd=="capture":
			var site=g.lookup.get(u.mark)
			if site==null or site.team!=t.id or site.contested:continue
			if site.kind=="gold" and t.campaign==1 and g.elapsed<39:continue
			if site.team==t.id and g.economy.count(t,"outpost")==0 and g.elapsed>106 and g.economy.can(t,"outpost")=="" and not t.buildings.any(func(b):return b.kind=="outpost"):
				var place=g.cell(t.id,site.p+Vector2(270,177))
				if g.construction.check_site(t,"outpost",place)=="":g.session.ai_order(t.id,"outpost",place.x,place.y)
		if u.cmd=="attack" or u.cmd=="boss":continue
		if u.p.distance_to(t.base)<700 and home<(1 if g.elapsed<35 else 2):
			home+=1
			continue
		free.append(u)
	if free.size()<2 and g.phase<3:return
	if free.is_empty():return
	if g.phase==3 or (t.campaign>1 and t.campaign%3==2):
		g.session.ai_squad(t.id,"boss",free)
		t.campaign+=1
		return
	if t.campaign>0 and (t.campaign%4==3 or (t.id==1 and t.campaign==2)):
		var target=g.teams[(t.id+(3 if t.id==1 else 1))%4]
		var b=g.economy.first(target,"camp")
		if b==null:b=g.economy.first(target,"hall")
		g.session.ai_squad(t.id,"attack",free,b.id)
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
		g.session.ai_squad(t.id,"capture",free,dest.id)
		t.campaign+=1
