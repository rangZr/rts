@tool
class_name ProjectileState
extends "res://game/domain/model/entity_state.gd"

var start: Vector2
var end: Vector2
var pow: int
var born: int
var due: int
var eta: float
var duration: float
var age: float
var enemy: RefCounted
