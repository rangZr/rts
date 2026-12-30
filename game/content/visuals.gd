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

const WORKER_ACTIONS = [
	"idle","run","run_hammer","run_axe","run_pickaxe","run_knife","run_gold","run_wood","run_meat",
	"interact_axe","interact_pickaxe","interact_knife","interact_hammer"
]

static func worker_sheet(race: int, team: int, source: String, exists: Callable = ResourceLoader.exists) -> String:
	var prefix=str(team)+"/"
	if race==3:prefix="undead/"
	if race==2:prefix="orc/"
	if race==1:prefix="elf/"
	if exists.call("res://art/"+prefix+source+".png"):return prefix+source
	if race==2 and source=="pawn_run" and exists.call("res://art/orc/pawn_move.png"):
		return "orc/pawn_move"
	if race==2 and exists.call("res://art/"+str(team)+"/"+source+".png"):
		return str(team)+"/"+source
	return "0/"+source

static func building_sheet(id: String, team: int, exists: Callable = ResourceLoader.exists) -> String:
	var landmark=Catalog.get_landmark_def(id)
	var building=Catalog.get_building_def(id)
	var prefix=str(team)+"/"
	var requested=landmark.visual_id if landmark!=null else building.visual_id
	if exists.call("res://art/"+prefix+requested+".png"):return prefix+requested
	var fallback=landmark.fallback_visual_id if landmark!=null else Catalog.get_building_def("house").visual_id
	if exists.call("res://art/"+prefix+fallback+".png"):return prefix+fallback
	return "0/"+fallback

static func has_building_sheet(id:String)->bool:
	var building=Catalog.get_building_def(id)
	return (building!=null and not building.procedural) or Catalog.get_landmark_def(id)!=null
