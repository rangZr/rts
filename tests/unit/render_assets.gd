extends SceneTree
const Catalog=preload("res://game/content/catalog.gd")
const Visuals=preload("res://game/content/visuals.gd")
const Store=preload("res://game/presentation/render/texture_store.gd")
const Units=preload("res://game/presentation/render/unit_renderer.gd")
const Model=preload("res://game/domain/model/types.gd")
var failures:=0
var checks:=0
var actual: Dictionary={}
var store=Store.new()

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func inspect(id:String,requested:String,chosen:String,prefix:=""):
	var texture=store.texture(prefix+chosen)
	check(texture!=null and texture.get_height()>0 and texture.get_width()>0,id+" unavailable "+prefix+chosen)
	check(texture==store.texture(prefix+chosen),id+" texture cache")
	if requested!=chosen:actual[[id,requested,chosen]]=true

func _initialize():
	var actor=Model.Unit.new()
	actor.face=-1
	actor.p=Vector2(300,100)
	var vectors=[Vector2.DOWN,Vector2.UP,Vector2.LEFT,Vector2.RIGHT]
	for i in 4:
		actor.target=actor.p+vectors[i]*10
		actor.path=PackedVector2Array()
		check(Units.generated_direction_row(actor)==i,"target row "+str(i))
		actor.path=PackedVector2Array([actor.p-vectors[i]*20])
		check(Units.generated_direction_row(actor)==(i^1),"path priority "+str(i))
	actor.path=PackedVector2Array()
	actor.target=actor.p+Vector2(1,0)
	check(Units.generated_direction_row(actor)==2,"face threshold")
	actor.face=1
	check(Units.generated_direction_row(actor)==3,"positive face")
	for unit in Catalog.groups.units:
		inspect(unit.id,unit.visual_id,Visuals.unit_sheet(unit.id))
		var absent=Visuals.unit_sheet(unit.id,func(_p):return false)
		check(absent==unit.fallback_visual_id and store.texture(absent)!=null,"missing "+unit.id)
	for team in 4:
		var prefix=str(team)+"/"
		for landmark in Catalog.groups.landmarks:
			inspect(landmark.id,landmark.visual_id,Visuals.building_sheet(landmark.id,team).trim_prefix(prefix),prefix)
		for building in Catalog.groups.buildings:
			if building.id in ["wall","farm"]:continue # drawn procedurally
			inspect(building.id,prefix+building.visual_id,Visuals.building_sheet(building.id,team))
		for race in 4:
			var kind=["human","elf","orc","undead"][race]
			for action in Visuals.WORKER_ACTIONS:
				var source="pawn_"+action
				var requested=(kind+"/" if race>=2 else prefix)+source
				inspect(kind+"_worker",requested,Visuals.worker_sheet(race,team,source))
	var registered=JSON.parse_string(FileAccess.get_file_as_string("res://artifacts/fallback-assets.json"))
	for entry in registered:
		var key=[entry.content_id,entry.requested_visual_id,entry.fallback_visual_id]
		check(entry.reason!="" and actual.erase(key),"unneeded or duplicate fallback "+str(key))
	check(actual.is_empty(),"missing fallback records "+str(actual.keys()))
	print("RENDER ",checks," checks, ",registered.size()," registered fallbacks, ",failures," failures")
	quit(int(failures>0))
