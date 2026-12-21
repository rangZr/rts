@tool
class_name UnitState
extends "res://game/domain/model/vital_state.gd"

var content_id: String
var anim: String
var task: String
var signature: String
var cmd: String
var labor: int
var riding: int
var cargo: int
var race: int
var mark: int
var foe: int
var stance: int
var supply: int
var anim_time: float
var cool: float
var hurt: float
var stuck: float
var damage_scale: float
var speed_scale: float
var range_scale: float
var revive: float
var scan: float
var follow_speed: float
var dust: float
var gate: float
var walk: bool
var moving: bool
var locked: bool
var safe: bool
var repath: bool
var attack_tags: Array
var defense_tags: Array
var home: Vector2
var target: Vector2
var dest: Vector2
var personal: Vector2
var anchor: Vector2
var slot: Vector2
var path: PackedVector2Array
var next: Variant
var work: Variant
var hold: Variant
var face: Variant
var ai: Variant
var site: RefCounted
var dropoff: RefCounted

func drawing_copy():
	var copy=get_script().new()
	for property in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			copy.set(property.name,get(property.name))
	return copy
