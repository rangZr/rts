extends SceneTree
const Content=preload("res://game/content/catalog.gd")
const Visuals=preload("res://game/content/visuals.gd")
var failures=0

func check(value: bool, label: String):
	if not value:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	var errors=Content.validate()
	check(errors.is_empty(),str(errors))
	var groups=Content.groups.duplicate()
	groups.units=groups.units.duplicate()
	var removed=groups.units.pop_back()
	check(not Content.validate(groups).is_empty(),"missing roster unit")
	groups.units.append(removed)
	groups.units.append(removed)
	check(not Content.validate(groups).is_empty(),"duplicate definition")
	check(Content.roster(0,"camp")[0]=="human_spearman","ordered camp roster")
	var unit=Content.get_unit_def("human_spearman")
	check(unit==Content.get_unit_def(Content.roster(0)[0]) and unit.cost.is_read_only(),"single immutable unit data")
	var fallback=JSON.parse_string(FileAccess.get_file_as_string("res://artifacts/fallback-assets.json"))
	for u in Content.groups.units:
		var sheet=Visuals.unit_sheet(u.id)
		check(ResourceLoader.exists("res://art/"+sheet+".png"),"no model "+u.id)
		if sheet!=u.visual_id:
			check(fallback.any(func(f):return f.content_id==u.id and f.requested_visual_id==u.visual_id and f.fallback_visual_id==sheet and f.reason!=""),"unregistered "+u.id)
	check(Visuals.unit_sheet("human_gunner",func(_path):return false)==unit.visual_id,"missing model fallback")
	print("CATALOG ",Content.groups.size()," groups, ",failures," failures")
	quit(int(failures>0))
