@tool
class_name LandmarkDef
extends RefCounted

var _row: Dictionary

func _init(row: Dictionary):
	_row = row

var id: String:
	get: return _row.id
var race: int:
	get: return _row.race
var age: int:
	get: return _row.age
var name: String:
	get: return _row.name
var effect: String:
	get: return _row.effect
var hp: int:
	get: return _row.hp
var footprint: Array:
	get: return _row.footprint
var cost: Array:
	get: return _row.cost
var visual_id: String:
	get: return _row.visual_id
var fallback_visual_id: String:
	get: return _row.fallback_visual_id
