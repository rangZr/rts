extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Content=preload("res://game/content/catalog.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func building_info_right(hud):
	var o=hud.app.selected
	if o.kind=="wall":return
	var unit_def=Content.get_unit_def(str((o.content_id if o.is_unit else "")))
	var is_unit=unit_def!=null or ((o.is_unit) and o.kind not in ["lord","worker"])
	var title=hud.game.unit_label(hud.home,str((o.content_id if o.is_unit else o.kind))) if is_unit else Paint.R.NAME.get(o.kind,o.kind)
	hud.label(title,Vector2(1145,568),16,Paint.GOLD,1)
	var line1=""
	var line2=""
	var line3=""
	if o.kind in Paint.R.ALL_LANDMARK_KEYS:
		var definition=Content.get_landmark_def(o.kind)
		line1=Zh.LANDMARK_AGE%int(definition.age) if definition!=null else Zh.LANDMARK
		line2=str(definition.effect) if definition!=null else ""
		line3=Zh.CONSTRUCTING if o.build<1.0 else Zh.ACTIVE
	elif is_unit:
		var stats=o.stats
		line1=Content.unit_description(str((o.content_id if o.is_unit else "")))
		if line1=="":line1=Paint.R.TIP.get(o.kind,Zh.UNIT_DESCRIPTION)
		line2=Zh.UNIT_STATS%[stats[1],stats[2],stats[4]]
		line3=Zh.SUPPLY%int(unit_def.supply) if unit_def!=null else ""
	elif o.kind=="farm":
		line1=Zh.FOOD_RATE%o.food_rate
		line2=Zh.FARM_PICKUP
		line3=Zh.MILL_AURA
	elif o.kind=="mill":
		line1=Zh.FOOD_POINT
		line2=Zh.FOOD_BONUS
		line3=Zh.FOOD_STORAGE
	elif o.kind=="wood":
		line1=Zh.WOOD_POINT
		line2=Zh.LOGGING
		line3=Zh.WOOD_STORAGE
	elif o.kind=="mine":
		line1=Zh.ORE_POINT
		line2=Zh.MINING
		line3=Zh.ORE_STORAGE
	elif o.kind=="worker":
		line1=Zh.WORKER_DESCRIPTION
		line2=Zh.WORK_TASK+([Zh.WOOD,Zh.ORE,Zh.FOOD,Zh.GOLD][clampi(int(o.labor),0,3)])
		line3=""
	else:
		line1=Paint.R.TIP.get(o.kind,"")
		line2=""
		line3=""
	var lines=[line1,line2,line3]
	var y=603
	for line in lines:
		if line!="":
			hud.label(line.left(18),Vector2(1037,y),13,Paint.PAPER if y==603 else Paint.MUTED,0,0)
			y+=25
	if (o.has_hp):
		hud.gauge(Rect2(1037,681,190,9),clampf(float(o.hp)/maxf(1.0,float(o.max)),0,1),Paint.R.TINT[o.team])
		hud.label(Zh.HP_DETAIL%[o.hp,o.max],Vector2(1132,704),11,Paint.FOAM,1)
