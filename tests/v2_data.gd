extends SceneTree
const Registry=preload("res://game/content_registry.gd")
func _initialize():
	var errors=Registry.validate_all()
	if not errors.is_empty():
		for error in errors: printerr(error)
		quit(1)
	else:
		print("V2 DATA OK ",Registry.HUMAN_UNITS.size())
		quit(0)
