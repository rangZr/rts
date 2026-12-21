@tool
class_name RaceDef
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
var roster: Array:
	get: return _row.roster
var hero: String:
	get: return _row.hero
var techs: Array:
	get: return _row.techs
var landmarks: Array:
	get: return _row.landmarks
