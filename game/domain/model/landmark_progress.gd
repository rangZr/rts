@tool
class_name LandmarkProgress
extends RefCounted

var id: String
var state: String
var remain: float
var building_id: int
var tile: Vector2i

func wire() -> Dictionary:
	return {"id":id,"state":state,"remain":remain,"building_id":building_id,"tile":tile}
