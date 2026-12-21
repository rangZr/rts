@tool
class_name UnitDef
extends RefCounted

var _row: Dictionary
var _stats: Array

func _init(row: Dictionary):
	_row = row
	_stats=[hp,attack,attack_range,attack_interval,speed]
	_stats.make_read_only()

func combat_stats() -> Array:
	return _stats

var id: String:
	get: return _row.id
var race: int:
	get: return _row.race
var age: int:
	get: return _row.age
var name: String:
	get: return _row.name
var tier: int:
	get: return _row.tier
var role: String:
	get: return _row.role
var cost: Array:
	get: return _row.cost
var supply: int:
	get: return _row.supply
var hp: int:
	get: return _row.hp
var attack: int:
	get: return _row.attack
var attack_interval: float:
	get: return _row.attack_interval
var attack_range: int:
	get: return _row.attack_range
var speed: int:
	get: return _row.speed
var attack_tags: Array:
	get: return _row.attack_tags
var defense_tags: Array:
	get: return _row.defense_tags
var counter_damage: Dictionary:
	get: return _row.counter_damage
var train_time: int:
	get: return _row.train_time
var required_building: String:
	get: return _row.required_building
var signature: String:
	get: return _row.signature
var visual_key: String:
	get: return _row.visual_key
var sort_order: int:
	get: return _row.sort_order
var description: String:
	get: return _row.description
var visual_id: String:
	get: return _row.visual_id
var fallback_visual_id: String:
	get: return _row.fallback_visual_id
var mechanic: String:
	get: return _row.mechanic
var extra_buildings: Array:
	get: return _row.extra_buildings
var playable: bool:
	get: return _row.playable
