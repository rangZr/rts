extends SceneTree
const Game=preload("res://game/match.gd")
const View=preload("res://game/presentation/world_view/map_textures.gd")
var failures:=0
var checks:=0

func check(ok:bool,name:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",name)

func _initialize():
	var state=Game.new(0,17)
	var map=state.field
	var view=View.new(map)
	var image=view.map_texture()
	check(image==view.map_texture() and image.get_size()==Vector2(128,128),"map cached")
	var fog=view.fog_texture()
	check(fog==view.fog_texture() and view.uploaded==0,"shroud cached")
	var team=state.teams[0]
	check(map.fog.ever_seen(team.base) and map.fog.visible(team.base),"initial visibility")
	for i in 14:
		state.step()
		var expected=1+6*floori(float(i)/6)
		check(map.fog.explored_frame==expected,"six tick reveal "+str(i))
		check(fog==view.fog_texture() and view.uploaded==expected,"reuse fog texture")
	var other=Game.new(0,9731)
	var fresh=View.new(other.field)
	check(image!=fresh.map_texture() and fog!=fresh.fog_texture(),"per-world textures")
	check(image.get_image().get_data()!=fresh.map_texture().get_image().get_data(),"different terrain")
	var frame=state.session.read_view({"map_image":image})
	check(frame.map_image==image and frame.ui.is_read_only(),"minimap reference on detached frame")
	print("WORLD VIEW ",checks," checks, ",failures," failures")
	quit(int(failures>0))
