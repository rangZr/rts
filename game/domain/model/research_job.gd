@tool
class_name ResearchJob
extends RefCounted

var line: String
var id: String
var level: int
var remain: float
var total: float

func wire() -> Dictionary:
	return {"line":line,"id":id,"level":level,"remain":remain,"total":total}
