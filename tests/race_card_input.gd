extends SceneTree

## Exercises the same HUD action path as clicking a non-human production card.
## The regression used to stop at MatchState.apply_order with "无效指令".
const Main=preload("res://game/main.tscn")

var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	run.call_deferred()

func run():
	for race in [1,2,3]:
		var app=Main.instantiate()
		app.auto_check=true
		root.add_child(app)
		app.start(0,14000+race,false,race)
		await process_frame
		var game=app.world
		var team=game.teams[0]
		team.age=3
		team.level=3
		team.res=[999,999,999,999]
		game.construction.make(team,"school",Vector2i(4,1),true)
		for building_kind in ["camp","school"]:
			var roster:Array=game.production.roster_for_building(team,building_kind)
			check(not roster.is_empty(),"race %d has %s cards"%[race,building_kind])
			app._act(str(roster[0]))
			check(app.error=="","race %d %s card click accepted"%[race,building_kind])
		app.queue_free()
		await process_frame
	print("RACE CARD INPUT ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
