@tool
class_name TechDef
extends RefCounted

var _row: Dictionary

func _init(row: Dictionary):
	_row = row

var id: String:
	get: return _row.id
var race: int:
	get: return _row.race
var levels: int:
	get: return _row.levels
var research_time: Array:
	get: return _row.research_time
var base_cost: Array:
	get: return _row.base_cost
var name: String:
	get: return _row.name
var prerequisite: String:
	get: return _row.prerequisite
var classic: bool:
	get: return _row.classic
