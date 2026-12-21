extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Content=preload("res://game/content/catalog.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func selection(hud):
	var o=hud.app.selected
	if o!=null and o.kind=="wall":return
	var count=hud.app.selection.size()
	# Lords own the full lower panel. Return before the generic unit row is
	# drawn, otherwise the old name/status line overlaps the lord identity card.
	if count==1 and o!=null and o.kind=="lord":
		hud._hero_panel(o,hud.home)
		return
	if count==0:
		var faction=Paint.R.LORDS[o.team] if o.team>=0 else Zh.NEUTRAL
		var colour=Paint.R.TINT[o.team] if o.team>=0 else Paint.GOLD
		var object_kind=str(o.kind)
		hud.label(Paint.R.NAME.get(object_kind,object_kind if object_kind!="" else Zh.TARGET)+"   ·   "+faction,Vector2(217,628),19,colour)
		if (o.is_post):
			hud.label(Paint.R.BENEFIT.get(object_kind,Zh.NO_BENEFIT),Vector2(217,656),16,Paint.PAPER)
			var desc=Zh.SEND_SOLDIERS if o.team!=hud.home.id else Zh.CONTROLLED
			if o.contested:desc=Zh.CONTESTED
			elif o.contender>=0:desc=Paint.R.LORDS[o.contender]+Zh.CAPTURING%int(o.progress*100)
			hud.label(desc,Vector2(217,685),15,Paint.MUTED)
			hud.gauge(Rect2(504,670,207,14),o.progress if o.contender>=0 else (1.0 if o.team>=0 else 0.0),colour)
		elif (o.has_hp):
			hud.gauge(Rect2(216,648,219,13),float(o.hp)/o.max,colour)
			hud.label(Zh.HP_UNIT%[o.hp,o.max],Vector2(455,660),16,Paint.PAPER)
			var desc=Paint.R.TIP.get(o.kind,"")
			if o.kind=="hall":
				desc=Zh.HALL_LEVEL%hud.game.teams[o.team].level
			if o.kind=="worker":desc=Zh.WORKER_DESCRIPTION
			if o.kind=="bolt":desc=Zh.BOLT_ETA%(0.9+o.flight_time)
			hud.label(desc.left(32),Vector2(218,688),15,Paint.MUTED)
		else:hud.label(Zh.LABOR_HINT,Vector2(217,664),15,Paint.PAPER)
		return
	var msg=hud.game.unit_label(hud.home,str((o.content_id if o.is_unit else o.kind))) if count==1 else Zh.FORMATION%count
	if count==1 and o.kind=="lord":msg=Paint.R.RACE_LORDS[o.race]
	hud.label(msg,Vector2(213,633),18,Paint.R.TINT[hud.home.id])
	var cmd={"idle":Zh.PATROL,"march":Zh.MARCH,"capture":Zh.CAPTURE,"attack":Zh.ATTACK,"follow":Zh.FOLLOW,"boss":Zh.BOSS_ORDER,"hold":Zh.HOLD}.get(o.cmd,Zh.IDLE)
	hud.label(cmd,Vector2(213,661),15,Paint.MUTED)
	hud._btn(Rect2(207,669,97,27),"focus_group",Zh.FOCUS_UNIT,false,14)
	if count==1:
		var hp=float(o.hp)/o.max
		hud.gauge(Rect2(322,617,205,15),hp,Color("62d6a1"))
		hud.label("%d / %d"%[o.hp,o.max],Vector2(544,630),16,Paint.FOAM)
		var stats=o.stats
		var atk_tags="、".join(o.attack_tags)
		var def_tags="、".join(o.defense_tags)
		hud.label(Zh.HERO_STATS%[stats[1],stats[2],stats[4]],Vector2(321,657),16,Paint.PAPER)
		hud.label(Zh.TAGS%[atk_tags if atk_tags!="" else Zh.BASIC,def_tags if def_tags!="" else Zh.BASIC],Vector2(321,678),13,Paint.R.RACE_TINT[o.race],0,2)
		var unit_def=Content.get_unit_def(str((o.content_id if o.is_unit else "")))
		if unit_def!=null:
			hud.label(Zh.SUPPLY_AGE%[int(unit_def.supply),int(unit_def.age),str(unit_def.signature)],Vector2(321,698),12,Paint.FOAM,0,2)
		return
	for i in mini(count,18):
		var v=hud.game.lookup.get(hud.app.selection[i])
		if v==null:continue
		var p=Vector2(318+(i%9)*46,605+int(i/9)*46)
		var rect=Rect2(p,Vector2(43,44))
		var hot=hud._add(rect,"portrait"+str(v.id))
		hud.cutbox(rect,Paint.GOLD if hot else Paint.DIM,3)
		hud.cutbox(rect.grow(-2),Color("243f53"),2)
		if v.kind=="lord":hud.crown(p+Vector2(21,22),0.95)
		else:
			var content_id:=str(v.content_id)
			if content_id=="":content_id=hud.game.content_id_for(hud.home,str(v.kind))
			var supplied:String=str(hud.game.unit_art_key(content_id if content_id!="" else str(v.kind)))
			if supplied!="" and ResourceLoader.exists("res://art/"+supplied+".png"):
				hud.anim(supplied,p+Vector2(21,19),Vector2(43,43),0,0.39,Vector2(0.5,0.56))
			else:
				var definition=Content.get_unit_def(content_id)
				var model=str(definition.visual_key) if definition!=null else Paint.R.PERSON.get(v.kind,"warrior")
				hud.anim(str(hud.home.id)+"/"+model+"_idle",p+Vector2(21,19),Vector2(192,192),0,0.39,Vector2(0.5,0.5))
			var runtime=hud.game.runtime_mechanic_key(content_id,str(v.kind))
			if runtime in ["mage","monk"]:hud.gem(p+Vector2(30,10),4,Paint.CYAN)
			if runtime in ["raider","spear"]:hud.gem(p+Vector2(30,10),4,Paint.DANGER)
		hud.gauge(Rect2(p.x+3,p.y+35,37,7),float(v.hp)/v.max,Color("78d997"))
	if count<=9:hud.label(Zh.GROUP_HINT,Vector2(320,683),15,Paint.MUTED)
