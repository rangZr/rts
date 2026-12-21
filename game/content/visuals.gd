@tool
extends RefCounted
## Resolve presentation assets independently of combat mechanics.
const Catalog = preload("catalog.gd")

static func unit_sheet(id: String, exists: Callable = ResourceLoader.exists) -> String:
	var unit=Catalog.get_unit_def(id)
	if unit==null: return Catalog.get_unit_def("human_spearman").fallback_visual_id
	if not unit.visual_id.is_empty() and exists.call("res://art/"+unit.visual_id+".png"):
		return unit.visual_id
	return unit.fallback_visual_id
