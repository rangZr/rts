@tool
class_name ProductionSystem
extends RefCounted
const Catalog=preload("res://game/content/catalog.gd")

static func training_error(state, team, unit) -> StringName:
	if unit.race!=team.race: return &"wrong_race"
	if (team.age if team.race==0 else team.level)<unit.age: return &"age_required"
	if state.count(team,unit.required_building)<=0: return &"building_required"
	for extra in unit.extra_buildings:
		if state.count(team,extra)<=0: return &"building_required"
	if not state.has_room_for(team,unit.id): return &"insufficient_supply"
	if team.trains.size()+team.train_queue.size()>=8: return &"queue_full"
	var price=state.price(team,unit.id)
	for j in price.size():
		if team.res[j]<price[j]: return &"insufficient_resources"
	return &"unavailable"

static func enqueue(state, team, id: String, quote: String):
	var unit=Catalog.get_unit_def(id)
	state.spend(team,quote)
	team.train_queue.append({"role":quote,"summon":team.race in [1,3]})
	state._train(team,0.0)
	if team.id==state.viewer:
		state.notice(unit.name+"已加入训练队列",team.id)
		state.audio("coin")
