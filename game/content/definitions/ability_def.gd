@tool
class_name AbilityDef
extends RefCounted

var _row: Dictionary

func _init(row: Dictionary):
	_row = row

var id: String:
	get: return _row.id
var cost: int:
	get: return _row.cost
var cooldown: int:
	get: return _row.cooldown
var name: String:
	get: return _row.name
