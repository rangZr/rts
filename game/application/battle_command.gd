@tool
class_name BattleCommand
extends RefCounted

var command_id: StringName
var player_slot: int
var tick: int
var sequence: int
var payload: Dictionary

func _init(id: StringName, slot: int, at_tick: int, number: int, fields: Dictionary = {}):
	command_id=id
	player_slot=slot
	tick=at_tick
	sequence=number
	payload=fields.duplicate(true)
