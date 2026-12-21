@tool
class_name BattleReadModel
extends RefCounted

const Catalog=preload("res://game/content/catalog.gd")
const Visuals=preload("res://game/content/visuals.gd")
var _source: WeakRef

func _init(state):
	_source=weakref(state)

func production_card(slot: int, id: String) -> Dictionary:
	var unit=Catalog.get_unit_def(id)
	if unit==null: return {}
	var state=_source.get_ref()
	var team=state.teams[slot]
	var card={"id":unit.id,"name":unit.name,"description":unit.description,
		"visual_id":Visuals.unit_sheet(id),"time":unit.train_time,"cost":state.economy.price(team,id),
		"building":Catalog.get_building_def(unit.required_building).name,"issue":state.economy.can(team,id)}
	card.cost.make_read_only()
	card.make_read_only()
	return card
