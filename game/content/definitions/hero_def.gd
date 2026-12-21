@tool
class_name HeroDef
extends RefCounted

var _row: Dictionary

func _init(row: Dictionary):
	_row = row

var id: String:
	get: return _row.id
var race: int:
	get: return _row.race
var name: String:
	get: return _row.name
var passive: String:
	get: return _row.passive
var abilities: Array:
	get: return _row.abilities
var stats: Array:
	get: return _row.stats
