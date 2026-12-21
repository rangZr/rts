@tool
class_name BuildingState
extends "res://game/domain/model/vital_state.gd"

var tile: Vector2i
var wall_axis: Vector2i
var charge: float
var repair: float
var field: float
var since: float
var cool: float
var ruin: float
var last_hit: float
var passage_until: float
var rally: Variant
var build: Variant
var tree_stage: int = 1
var builder: int
var gate: bool
var open: bool
var auto_gate: bool
