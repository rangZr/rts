extends "res://game/app/controller.gd"
## Both hotkeys and the card tray use the same data-driven ordering.
const Catalog=preload("res://game/content/catalog.gd")

func cards(section:int)->Array:
	if app.world==null:return []
	return Catalog.deck(app.world.teams[app.world.viewer].race,section)

func card(section:int,i:int)->String:
	var entries=cards(section)
	return entries[i] if i>=0 and i<entries.size() else ""

func card_count(section:int)->int:
	return cards(section).size()

func card_label(section:int,i:int,k:String)->String:
	match section:
		0,1:return Catalog.get_building_def(k).name
		2:return Catalog.get_unit_def(k).name
		3:
			var tech=Catalog.get_tech_def(k)
			if tech.levels==1:return tech.name
			var level=cards(section).slice(0,i).count(k)
			return tech.name+" · "+["I","II","III"][clampi(level,0,2)]
		4:return Catalog.get_landmark_def(k).name
	return ""
