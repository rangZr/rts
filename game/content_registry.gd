@tool
class_name ContentRegistry
extends "res://game/content/catalog.gd"
## P1 bridge for old callers. Remove once catalog consumers and LAN aliases are tested.
static func validate_all() -> Array[String]:
	return validate()
