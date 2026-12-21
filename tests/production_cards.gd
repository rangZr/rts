extends SceneTree
const Visuals=preload("res://game/content/visuals.gd")

## Regression coverage for the player-facing barracks and magic-academy cards.
## Every faction must expose eight independent definitions, split by the
## building that actually trains the unit, with a valid faction portrait or the
## human spearman fallback.
const Game=preload("res://game/match.gd")
const Content=preload("res://game/content/catalog.gd")

var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	for race_index in Content.RACES.size():
		var game=Game.new(0,12000+race_index,0,race_index)
		var team=game.teams[0]
		team.age=3
		team.level=3
		game.construction.make(team,"school",Vector2i(4,1),true)
		var roster:Array=Content.RACES[race_index].roster
		check(roster.size()==8,"race %d exposes eight roster cards"%race_index)
		check(game.production.roster_for_building(team,"camp").size()+game.production.roster_for_building(team,"school").size()==8,"race %d cards split between camp and school"%race_index)
		for id in roster:
			var definition=Content.get_unit_def(str(id))
			check(definition!=null,"definition exists "+str(id))
			var art:=Visuals.unit_sheet(str(id))
			check(ResourceLoader.exists("res://art/"+art+".png"),"portrait asset exists "+str(id)+" -> "+art)
			if definition!=null:
				check(str(definition.required_building) in ["camp","school"],"production building is explicit "+str(id))
		for building_kind in ["camp","school"]:
			for id in game.production.roster_for_building(team,building_kind):
				team.res=[999,999,999,999]
				check(game.economy.can(team,id)=="","card can train "+str(id)+" from "+building_kind)
				# This is the same serialized path used by a UI click and by LAN
				# orders. It must accept the immutable ID for every race.
				check(game.session.order(0,str(id)).text=="","serialized card order accepted "+str(id))
				break
	print("PRODUCTION CARDS ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
