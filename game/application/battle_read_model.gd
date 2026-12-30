@tool
class_name BattleReadModel
extends RefCounted
## A detached frame. No live entities, session, scene or input callbacks are retained.
const Catalog=preload("res://game/content/catalog.gd")
const Visuals=preload("res://game/content/visuals.gd")
const R=preload("res://game/rules.gd")

var viewer: int
var winner: int
var lethal: String
var mode: int
var elapsed: float
var boss: int
var full: int
var opening_hp: int
var phase: int
var meadow: bool
var no_fog: bool
var map_image: Texture2D
var placement_flight: float
var ui: Dictionary
var teams: Array=[]
var posts: Array=[]
var monsters: Array=[]
var shots: Array=[]
var notices: Array=[]
var logbook: Array=[]
var lookup: Dictionary={}
var _visible: Dictionary={}
var _cards: Dictionary={}
var _humans: int

static func freeze(value):
	if value is Dictionary:
		if value.is_read_only():return value
		for key in value:freeze(value[key])
		value.make_read_only()
	elif value is Array:
		if value.is_read_only():return value
		for element in value:freeze(element)
		value.make_read_only()
	return value

func _init(state, screen: Dictionary={}):
	viewer=state.viewer
	winner=state.winner
	lethal=state.lethal
	mode=state.mode
	elapsed=state.elapsed
	boss=state.boss
	full=state.full
	opening_hp=state.opening_hp
	phase=state.phase
	meadow=state.meadow
	_humans=state.humans
	no_fog=state.field.fog.no_fog
	ui=screen.duplicate(true)
	map_image=ui.get("map_image")
	if ui.get("placement","")=="bolt":
		placement_flight=state.ability.flight_time(state.spot(viewer,ui.build_tile)-Vector2(0,124))
	for t in state.teams:teams.append(_team(state,t))
	for s in state.posts:
		var point={"id":s.id,"team":s.team,"kind":s.kind,"p":s.p,"progress":s.progress,
			"contested":s.contested,"contender":s.contender,"is_post":true,"is_unit":false,"has_hp":false}
		lookup[s.id]=point
		posts.append(point)
		_visible[s.p]=state.vision(s.p)
	for m in state.monsters:
		_visible[m.p]=state.vision(m.p)
		var monster={"id":m.id,"p":m.p,"kind":m.kind,"team":m.team,"hp":m.hp,"max":m.max,
			"has_hp":true,"is_post":false,"is_unit":false}
		monsters.append(monster)
		lookup[m.id]=monster
	for s in state.shots:shots.append({"kind":s.kind,"eta":s.eta,"team":s.team,"pow":s.pow})
	for n in state.notices:notices.append({"text":n.text,"age":n.age,"team":n.team})
	for e in state.logbook:logbook.append({"when":e.when,"hp":e.hp,"kind":e.kind,"team":e.team,"amount":e.amount})
	ui.selected=lookup.get(ui.get("selected_id",0))
	var home=state.teams[viewer]
	var ids=Catalog.roster(home.race)
	ids.append_array(["thunder","meteor","verdict","soulmist","rally","trade","repair","crown"])
	for key in ui.get("cards",[]):ids.append(key)
	for key in R.TIP:
		if key not in ids:ids.append(key)
	for id in ids:
		if not _cards.has(id):_cards[id]=_card(state,home,id)
	for collection in [teams,posts,monsters,shots,notices,logbook,lookup,_visible,_cards,ui]:
		freeze(collection)

func _team(state,t) -> Dictionary:
	var view={"id":t.id,"race":t.race,"base":t.base,"level":t.level,"score":t.score,
		"buildings":[],"people":[],"cast":null}
	_visible[t.base]=state.vision(t.base)
	for b in t.buildings:
		var site={"id":b.id,"kind":b.kind,"team":b.team,"hp":b.hp,"max":b.max,"p":b.p,"build":b.build,
			"is_unit":false,"is_post":false,"has_hp":true}
		if b.kind=="bolt":site.flight_time=state.ability.flight_time(b.p-Vector2(0,124))
		if b.kind=="farm":site.food_rate=state.economy.farm_food_per_minute(state.teams[viewer],b)
		_visible[b.p]=state.vision(b.p)
		lookup[b.id]=site
		view.buildings.append(site)
	for u in t.people:
		var person={"id":u.id,"kind":u.kind,"content_id":u.content_id,"team":u.team,"p":u.p,
			"is_unit":true,"is_post":false,"has_hp":true,"hp":u.hp,"max":u.max,"away":u.away,
			"stance":u.stance,"cmd":u.cmd,"labor":u.labor,"race":u.race,
			"attack_tags":u.attack_tags.duplicate(),"defense_tags":u.defense_tags.duplicate(),
			"stats":state.combat.unit_stats(u).duplicate()}
		_visible[u.p]=state.vision(u.p)
		lookup[u.id]=person
		view.people.append(person)
	view.lord=lookup[t.lord.id]
	if t.cast!=null:view.cast={"end":t.cast.end,"kind":t.cast.kind,"power":t.cast.power}
	if t.id==viewer:
		view.merge({"res":t.res.duplicate(),"items":t.items.duplicate(),"tech":t.tech.duplicate(),
			"hero_level":t.hero_level,"hero_xp":t.hero_xp,"hero_cool":t.hero_cool.duplicate(),
			"villagers":t.villagers,"soul":t.soul,"worker_auto":t.worker_auto,"labor_focus":t.labor_focus,
			"jobs_done":t.jobs_done,"kills":t.kills,"best":t.best,"cool":t.cool.duplicate(),
			"civilian_cap":state.economy.civilian_cap(t),"army_supply":state.economy.army_supply(t),
			"military_cap":state.economy.military_cap(t),"counts":t.count.duplicate(),
			"trains":[],"train_queue":[]})
		for tr in t.trains:view.trains.append({"role":tr.role,"remain":tr.remain,"building_id":tr.building_id})
		for tr in t.train_queue:view.train_queue.append({"role":tr.role})
	return view

func _card(state,t,id:String) -> Dictionary:
	var card={"id":id,"cost":state.economy.price(t,id),"issue":state.economy.can(t,id)}
	var unit=Catalog.get_unit_def(id)
	if unit!=null:
		card.merge({"name":unit.name,"description":unit.description,"visual_id":Visuals.unit_sheet(id),
			"time":unit.train_time,"building":Catalog.get_building_def(unit.required_building).name})
	if id in ["thunder","meteor","verdict"]:
		card.power=state.ability.power(t,id)
		card.travel=state.ability.travel(t,id)
	return card

func production_card(slot:int,id:String)->Dictionary:
	if slot!=viewer:return {}
	return _cards.get(id,{})

func vision(p:Vector2)->bool:
	return _visible.get(p,false)

func is_player(slot:int)->bool:
	return bool(_humans & (1<<slot))

func unit_label(team,id:String)->String:
	if id=="worker":return R.race_unit_name(team.race,"worker")
	var unit=Catalog.get_unit_def(id)
	return unit.name if unit!=null else R.race_unit_name(team.race,id)

func unit_art_key(id:String)->String:
	return Visuals.unit_sheet(id)

func unit_info(id:String):
	var unit=Catalog.get_unit_def(id)
	if unit==null:return null
	return freeze({"id":unit.id,"name":unit.name,"age":unit.age,"signature":unit.signature,
		"description":unit.description,"role":unit.role,"supply":unit.supply,"mechanic":unit.mechanic})

func portrait(race:int,id:String):
	var unit=Catalog.get_unit_def(id)
	if unit==null:unit=Catalog.unit_for(race,id)
	if unit==null:return null
	return freeze({"sheet":Visuals.unit_sheet(unit.id),"role":unit.role,"mechanic":unit.mechanic})

func landmark_info(id:String):
	var landmark=Catalog.get_landmark_def(id)
	if landmark==null:return null
	return freeze({"age":landmark.age,"effect":landmark.effect})

func building_sheet(id:String)->String:
	if not Visuals.has_building_sheet(id):return ""
	return Visuals.building_sheet(id,viewer)

func equipment(id:String):
	var item=Catalog.get_item_def(id)
	return freeze({"name":item.name,"effect":item.effect}) if item!=null else null

func hero_skill_names(race:int)->Array:
	return freeze(Catalog.hero_for(race).abilities.map(func(id):return Catalog.get_ability_def(id).name))

func roster_names(race:int)->Array:
	return freeze(Catalog.roster(race).map(func(id):return Catalog.get_unit_def(id).name))

func roster_for_building(team,site:String)->Array:
	return freeze(Catalog.roster(team.race,site))

func training_counts(race:int)->Array:
	var result=[]
	for id in ["camp","school"]:
		result.append(Catalog.get_building_def(id).name)
		result.append(Catalog.roster(race,id).size())
	return freeze(result)

func can(_team,id:String)->String:
	return _cards[id].issue

func price(_team,id:String)->Array:
	return _cards[id].cost

func power(_team,id:String)->int:
	return _cards[id].power

func travel(_team,id:String)->float:
	return _cards[id].travel
