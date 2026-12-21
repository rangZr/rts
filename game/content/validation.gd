@tool
extends RefCounted

static func validate(groups: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	for required in ["units","buildings","races","heroes","abilities","techs","items","landmarks"]:
		if not groups.has(required):errors.append("missing group "+required)
	if not errors.is_empty():return errors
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
	var race_ids: Dictionary={}
	var listed_sites: Dictionary={}
	for race in groups.races:
		if race.race<0 or race.race>=4 or race_ids.has(race.race):errors.append("bad race index "+race.id)
		race_ids[race.race]=true
		if race.opening_roster.size()!=5:errors.append("bad opening formation "+race.id)
		for id in race.opening_roster:
			if not race.roster.has(id):errors.append("unknown opening unit "+id)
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
			if listed_sites.has(id) or not by_type.landmarks.has(id) or by_type.landmarks[id].race!=race.race:
				errors.append("bad landmark "+id)
			listed_sites[id]=true
		var research={}
		for id in race.techs:
			if research.has(id) or not by_type.techs.has(id) or by_type.techs[id].race not in [-1,race.race]:
				errors.append("bad research "+id)
			research[id]=true
		if not by_type.heroes.has(race.hero) or by_type.heroes[race.hero].race!=race.race:
			errors.append("bad hero "+race.hero)
	for hero in groups.heroes:
		if hero.abilities.size()!=3 or hero.stats.size()!=5:errors.append("incomplete hero "+hero.id)
		var skills={}
		for id in hero.abilities:
			if skills.has(id):errors.append("duplicate ability "+id)
			skills[id]=true
			if not by_type.abilities.has(id): errors.append("unknown ability "+id)
	for u in groups.units:
		if u.playable!=playable.has(u.id): errors.append("unlisted playable unit "+u.id)
		if not by_type.buildings.has(u.required_building): errors.append("bad production site "+u.id)
		for extra in u.extra_buildings:
			if not by_type.buildings.has(extra):errors.append("bad extra building "+extra)
		if u.train_time<=0 or u.hp<=0 or u.attack_interval<=0 or u.cost.size()!=4: errors.append("bad stats "+u.id)
		if "法术单位" in u.defense_tags: errors.append("retired defense tag "+u.id)
		if u.fallback_visual_id.is_empty(): errors.append("missing fallback "+u.id)
	var positions=[{},{}]
	for building in groups.buildings:
		if building.deck_order.size()!=2:errors.append("invalid deck positions "+building.id)
		else:
			for section in 2:
				var index=building.deck_order[section]
				if index<0:continue
				if positions[section].has(index):errors.append("duplicate deck position "+building.id)
				positions[section][index]=true
	for site in groups.landmarks:
		if not listed_sites.has(site.id) or site.fallback_visual_id.is_empty():
			errors.append("invalid landmark "+site.id)
	for structure in groups.buildings+groups.landmarks:
		if structure.hp<=0 or structure.footprint.size()!=2 or structure.footprint.min()<1:
			errors.append("invalid building "+structure.id)
		if structure.id!="hall" and structure.cost.size()!=4:errors.append("bad building price "+structure.id)
	for tech in groups.techs:
		if tech.levels<1 or tech.levels!=tech.research_time.size() or tech.base_cost.size()!=4 or tech.research_time.min()<=0:
			errors.append("bad technology "+tech.id)
	for ability in groups.abilities:
		if ability.cooldown<0 or ability.cost<0 or ability.duration<0 or ability.cast_time<0:
			errors.append("bad ability "+ability.id)
	var equipment_order={}
	for item in groups.items:
		if item.effect.is_empty() or item.stat.is_empty() or item.value<=0 or equipment_order.has(item.sort_order):
			errors.append("bad equipment "+item.id)
		equipment_order[item.sort_order]=true
	return errors
