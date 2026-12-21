@tool
extends RefCounted
## The TIDE4 short forms quote the original four-second job and original cost.
## Resolve the identity once without silently charging the modern card price.
const Catalog=preload("catalog.gd")

static func resolve(race: int, key: String) -> String:
	if not Catalog.LegacyTraining.TERMS.has(key):return ""
	var unit=Catalog.unit_for(race,key)
	return unit.id if unit!=null else ""

static func display_id(race: int, key: String) -> String:
	for id in Catalog.RACES[race].roster+Catalog.RACES[race].landmarks:
		var unit=Catalog.get_unit_def(id)
		var entry=unit if unit!=null else Catalog.get_landmark_def(id)
		if entry.name==key: return entry.id
	for building in Catalog.groups.buildings:
		if building.name==key: return building.id
	return key
