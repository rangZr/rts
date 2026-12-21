@tool
class_name MonsterState
extends "res://game/domain/model/vital_state.gd"

var guardian: bool
var guardian_type: int
var post_id: int
var target: int
var spawn: Vector2
var home: Vector2
var warn: float
var duration: float
var hit: float
var flash: float
var age: float
var strike: float
var victim: RefCounted
