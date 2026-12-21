@tool
extends RefCounted

static func validate(groups: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var ids := {}
	var by_type := {}
	for group in groups:
		var index := {}
		by_type[group] = index
		if groups[group].is_empty(): errors.append("no definitions in "+group)
		for entry in groups[group]:
			if entry.id.is_empty() or ids.has(entry.id):
				errors.append("duplicate or empty id "+entry.id)
			index[entry.id] = entry
			ids[entry.id] = true
			for prop in entry.get_script().get_script_property_list():
				if str(prop.name).begins_with("_") or prop.name=="RefCounted" or prop.usage & PROPERTY_USAGE_CATEGORY: continue
				if not entry._row.has(prop.name): errors.append(entry.id+" missing "+prop.name)
	if not errors.is_empty(): return errors
	var playable := {}
	if groups.races.size()!=4: errors.append("four races required")
	for race in groups.races:
		var orders := {}
		if race.roster.size()!=8 or race.landmarks.size()!=4: errors.append(race.id+" incomplete roster")
		for id in race.roster:
			var unit = by_type.units.get(id)
			if unit==null or unit.race!=race.race or not unit.playable or playable.has(id):
				errors.append("bad roster reference "+id)
				continue
			if orders.has(unit.sort_order): errors.append("duplicate sort order "+id)
			orders[unit.sort_order]=true
			playable[id]=true
		for id in race.landmarks:
			if not by_type.landmarks.has(id) or by_type.landmarks[id].race!=race.race:
				errors.append("bad landmark "+id)
		for id in race.techs:
			if not by_type.techs.has(id): errors.append("unknown research "+id)
		if not by_type.heroes.has(race.hero) or by_type.heroes[race.hero].race!=race.race:
			errors.append("bad hero "+race.hero)
	for hero in groups.heroes:
		for id in hero.abilities:
			if not by_type.abilities.has(id): errors.append("unknown ability "+id)
	for u in groups.units:
		if u.playable!=playable.has(u.id): errors.append("unlisted playable unit "+u.id)
		if not by_type.buildings.has(u.required_building): errors.append("bad production site "+u.id)
		if u.train_time<=0 or u.hp<=0 or u.attack_interval<=0 or u.cost.size()!=4: errors.append("bad stats "+u.id)
		if "法术单位" in u.defense_tags: errors.append("retired defense tag "+u.id)
		if u.fallback_visual_id.is_empty(): errors.append("missing fallback "+u.id)
	return errors
