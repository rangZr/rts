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
var cast_time: float:
	get: return _row.cast_time
var duration: float:
	get: return _row.duration
var travel_time: float:
	get: return _row.travel_time
var power: int:
	get: return _row.power
var power_per_site: int:
	get: return _row.power_per_site
var max_sites: int:
	get: return _row.max_sites
var damage_fraction: float:
	get: return _row.damage_fraction
var execute_percent: int:
	get: return _row.execute_percent
