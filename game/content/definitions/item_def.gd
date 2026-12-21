@tool
class_name ItemDef
extends RefCounted

var _row: Dictionary

func _init(row: Dictionary):
	_row = row

var id: String:
	get: return _row.id
var name: String:
	get: return _row.name
var effect: String:
	get: return _row.effect
var sort_order: int:
	get: return _row.sort_order
var stat: String:
	get: return _row.stat
var value: float:
	get: return _row.value
