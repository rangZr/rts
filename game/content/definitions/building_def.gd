@tool
class_name BuildingDef
extends RefCounted

var _row: Dictionary

func _init(row: Dictionary):
	_row = row

var id: String:
	get: return _row.id
var name: String:
	get: return _row.name
var description: String:
	get: return _row.description
var hp: int:
	get: return _row.hp
var footprint: Array:
	get: return _row.footprint
var age: int:
	get: return _row.age
var visual_id: String:
	get: return _row.visual_id
var cost: Array:
	get: return _row.cost
var deck_order: Array:
	get: return _row.deck_order
var procedural: bool:
	get: return _row.procedural
