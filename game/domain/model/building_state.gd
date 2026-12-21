@tool
class_name BuildingState
extends "res://game/domain/model/vital_state.gd"

var tile: Vector2i
var charge: float
var repair: float
var field: float
var since: float
var cool: float
var ruin: float
var last_hit: float
var rally: Variant
var build: Variant
var tree_stage: int = 1
var builder: int
