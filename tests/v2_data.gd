extends SceneTree
const Catalog=preload("res://game/content/catalog.gd")
func _initialize():
	var errors=Catalog.validate()
	if not errors.is_empty():
		for error in errors: printerr(error)
		quit(1)
	else:
		var total=0
		for group in Catalog.groups.values():total+=group.size()
		print("CONTENT ",Catalog.groups.size()," categories, ",total," definitions, ",Catalog.roster(0).size()," human cards")
		quit(0)
