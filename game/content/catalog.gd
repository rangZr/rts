@tool
class_name ContentCatalog
extends RefCounted
## Discover data scripts in both a source checkout and an exported resource pack.
const LegacyTraining=preload("legacy_training.gd")
const Validation = preload("res://game/content/validation.gd")
const TYPES = {
	"units":preload("definitions/unit_def.gd"),
	"buildings":preload("definitions/building_def.gd"),
	"races":preload("definitions/race_def.gd"),
	"heroes":preload("definitions/hero_def.gd"),
	"abilities":preload("definitions/ability_def.gd"),
	"techs":preload("definitions/tech_def.gd"),
	"items":preload("definitions/item_def.gd"),
	"landmarks":preload("definitions/landmark_def.gd")
}
static var groups := {}
static var _index := {}
static var RACES: Array

static func _static_init():
	for group in TYPES:
		var path: String = "res://game/content/data/"+group+"/"
		var files = ResourceLoader.list_directory(path)
		files.sort()
		var definitions := []
		var index := {}
		for file in files:
			if file.get_extension()!="gd": continue
			var source=load(path+file)
			for row in source.ROWS:
				var entry=TYPES[group].new(row)
				definitions.append(entry)
				index[entry.id]=entry
		index.make_read_only()
		if group=="items": definitions.sort_custom(func(a,b):return a.sort_order<b.sort_order)
		if group=="races": definitions.sort_custom(func(a,b): return a.race<b.race)
		definitions.make_read_only()
		groups[group]=definitions
		_index[group]=index
	groups.make_read_only()
	_index.make_read_only()
	RACES=groups.races

static func validate(candidate: Dictionary = groups) -> Array[String]:
	return Validation.validate(candidate)

static func get_unit_def(id: String):
	return _index.units.get(id)

static func get_race_def(id: String):
	return _index.races.get(id)

static func get_building_def(id: String):
	return _index.buildings.get(id)

static func get_landmark_def(id: String):
	return _index.landmarks.get(id)

static func get_hero_def(id: String):
	return _index.heroes.get(id)

static func get_ability_def(id: String):
	return _index.abilities.get(id)

static func get_tech_def(id: String):
	return _index.techs.get(id)

static func get_item_def(id: String):
	return _index.items.get(id)

static func unit_description(id: String) -> String:
	var unit=get_unit_def(id)
	return unit.description if unit!=null else ""

static func roster(race: int, building: String = "") -> Array:
	var units := []
	for id in RACES[race].roster:
		var unit=get_unit_def(id)
		if unit!=null and unit.playable and (building=="" or unit.required_building==building):
			units.append(unit)
	units.sort_custom(func(a,b):return a.sort_order<b.sort_order)
	return units.map(func(u):return u.id)

static func hero_for(race:int):
	return get_hero_def(RACES[race].hero)

static func unit_for(race:int,mechanic:String):
	for id in RACES[race].roster:
		var unit=get_unit_def(id)
		if unit.mechanic==mechanic:return unit
	return null

static func building_deck(section:int)->Array:
	if section<0 or section>1:return []
	var entries=groups.buildings.filter(func(b):return b.deck_order[section]>=0)
	entries.sort_custom(func(a,b):return a.deck_order[section]<b.deck_order[section])
	return entries.map(func(b):return b.id)

static func technology_deck(race:int)->Array:
	var cards=[]
	var lines=RACES[race].techs
	var count=1
	for id in lines:
		var tech=get_tech_def(id)
		if not tech.classic:count=maxi(count,tech.levels)
	for level in count:
		for id in lines:
			if level<get_tech_def(id).levels:cards.append(id)
	cards.append("final_verdict")
	return cards

static func deck(race:int,section:int)->Array:
	match section:
		0,1:return building_deck(section)
		2:return roster(race)
		3:return technology_deck(race)
		4:return RACES[race].landmarks
	return []

static func equipment_value(items:Array,stat:String,initial:float)->float:
	for id in items:
		var item=get_item_def(id)
		if item!=null and item.stat==stat:return item.value
	return initial

static func training_terms(key:String):
	var definition=get_unit_def(key)
	if definition!=null:return definition
	return LegacyTraining.TERMS.get(key)
