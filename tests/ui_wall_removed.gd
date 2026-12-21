extends SceneTree
const Catalog=preload("res://game/content/catalog.gd")
## The retired wall system must not leak into the player-facing command deck.
const R=preload("res://game/rules.gd")
var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	for race in Catalog.RACES:
		for section in 5:
			var deck=Catalog.deck(race.race,section)
			check(not deck.has("wall"),"wall absent from build deck")
			check(not deck.has("gate"),"gate absent from build deck")
			for id in deck:
				var entry=[Catalog.get_building_def,Catalog.get_building_def,Catalog.get_unit_def,Catalog.get_tech_def,Catalog.get_landmark_def][section].call(id)
				check(entry!=null and not (entry.name.contains("城墙") or entry.name.contains("城门")),"retired label absent")
	check(not R.LABELS.has("城墙"),"wall absent from category labels")
	print("UI WALL REMOVED ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
