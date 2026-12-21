extends SceneTree
const Catalog=preload("res://game/content/catalog.gd")
const REMOVED=["wall","gate","gate_toggle","gate_auto","recruit","wanderer"]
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
			for key in REMOVED:
				check(not deck.has(key),"no retired card "+key)
			for id in deck:
				var entry=[Catalog.get_building_def,Catalog.get_building_def,Catalog.get_unit_def,Catalog.get_tech_def,Catalog.get_landmark_def][section].call(id)
				check(entry!=null and not (entry.name.contains("城墙") or entry.name.contains("城门") or entry.name.contains("流民")),"retired label absent")
	for key in REMOVED:
		check(not R.NAME.has(key) and not R.TIP.has(key),"no label or tip for "+key)
	for title in ["城墙","城门","流民","招募"]:
		check(not R.LABELS.has(title),"absent from category labels "+title)
	print("UI WALL REMOVED ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
