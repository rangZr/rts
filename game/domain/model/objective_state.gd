@tool
class_name ObjectiveState
extends "res://game/domain/model/entity_state.gd"

var contender: int
var units: int
var guard_level: int
var guards_left: int
var guard_hp: int
var contested: bool
var poi: bool
var discovered: bool
var progress: Variant
var reward: Variant
var charge: Variant
var cleanup: float
