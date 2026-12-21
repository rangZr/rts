@tool
class_name CommandResult
extends RefCounted

var ok: bool
var code: StringName
var text: String
var data: Dictionary

func _init(status: StringName = &"ok", message: String = "", details: Dictionary = {}):
	code=status
	ok=status==&"ok"
	text=message
	data=details
