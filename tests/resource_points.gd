extends SceneTree
const Visuals=preload("res://game/content/visuals.gd")
const Catalog=preload("res://game/content/catalog.gd")
const Game=preload("res://game/match.gd")
const Rules=preload("res://game/rules.gd")
var failures:=0
var checks:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func find_site(game,team,kind:String)->Vector2i:
	for x in range(-9,9):
		for y in range(-5,5):
			var c=Vector2i(x,y)
			if game.construction.check_site(team,kind,c)=="":return c
	return Vector2i(999,999)

func _initialize():
	var game=Game.new(0,9917,0,0)
	var team=game.teams[0]
	check("mill" in Catalog.building_deck(0),"mill is in the economic building deck")
	check(Visuals.building_sheet("mill",0)=="0/house1","mill uses the house fallback model")
	var trees=game.economy.resource_nodes(team,"tree")
	var ore=game.economy.resource_nodes(team,"ore")
	check(not trees.is_empty(),"trees are real wood resource nodes")
	check(not ore.is_empty(),"ore is a real mineral resource node")
	var mill_site=find_site(game,team,"mill")
	check(mill_site!=Vector2i(999,999),"mill has a legal foundation")
	check(game.construction.build(team,"mill",mill_site)=="","mill can be built")
	for i in 600:game.step()
	check(game.economy.count(team,"mill")==1,"mill completes as an entity")
	check(game.economy.nearest_dropoff(team,"mill",game.economy.first(team,"farm").p).kind=="mill","food is delivered to the mill")
	check(game.economy.nearest_dropoff(team,"wood",trees[0].p).kind=="wood","wood is delivered to the lumber camp")
	var mine_site=find_site(game,team,"mine")
	check(mine_site!=Vector2i(999,999),"mine has a legal foundation near ore")
	check(game.construction.build(team,"mine",mine_site)=="","mine can be built near ore")
	for i in 600:game.step()
	check(game.economy.count(team,"mine")==1,"mine completes as an entity")
	check(game.economy.nearest_dropoff(team,"mine",ore[0].p).kind=="mine","ore is delivered to the mine")
	print("RESOURCE POINTS ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
