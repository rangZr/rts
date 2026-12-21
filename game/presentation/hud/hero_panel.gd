extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Content=preload("res://game/content/catalog.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func hero_panel(hud,o:Dictionary,t:Dictionary):
	# The selected lord uses the full lower rail. Four fixed columns keep the
	# identity, growth, equipment and skill controls from colliding at narrow
	# resolutions.
	var full_name:=str(Paint.R.RACE_LORDS[t.race])
	hud._add(Rect2(208,554,315,30),"lord_name")
	var short_name:=full_name.left(6)+"…" if full_name.length()>7 else full_name
	hud.crown(Vector2(235,585),0.72)
	hud.label(short_name,Vector2(270,578),19,Paint.R.RACE_TINT[t.race],0,2,Paint.INK,225)
	hud.label(Zh.LEVEL%t.hero_level,Vector2(270,603),15,Paint.GOLD,0,1)
	hud.label(Zh.HEALTH,Vector2(270,625),12,Paint.MUTED,0,1)
	hud.gauge(Rect2(310,615,106,12),float(o.hp)/maxf(1.0,o.max),Color("62d6a1"))
	hud.label("%d / %d"%[o.hp,o.max],Vector2(507,625),13,Paint.FOAM,2,1)
	hud.label(Zh.HERO_STATS%[o.stats[1],o.stats[2],o.stats[4]],Vector2(215,650),14,Paint.PAPER,0,1)
	hud.label(Zh.HERO_TAGS,Vector2(215,674),12,Color("c8bde5"),0,1)
	hud._btn(Rect2(215,686,88,22),"focus_group",Zh.FOCUS_UNIT,false,12)
	var cmd={"idle":Zh.PATROL,"march":Zh.MARCH,"capture":Zh.CAPTURE,"attack":Zh.ATTACK,"follow":Zh.FOLLOW,"boss":Zh.BOSS_ORDER,"hold":Zh.HOLD}.get(o.cmd,Zh.IDLE)
	hud.label(cmd,Vector2(316,702),12,Paint.MUTED,0,1)
	hud.box(532,556,2,145,Color("48677c"))
	var xp=float(t.hero_xp)/maxf(1.0,t.hero_level*100.0)
	hud.label(Zh.HERO_PROGRESS,Vector2(565,574),16,Paint.GOLD,0,2)
	hud.label(Zh.LEVEL%t.hero_level,Vector2(565,598),14,Paint.PAPER,0,1)
	hud.gauge(Rect2(640,588,205,13),xp,Color("e8b85d"))
	hud.label(Zh.XP%[t.hero_xp,t.hero_level*100],Vector2(845,619),13,Paint.FOAM,2,1)
	hud.label(Zh.PASSIVE,Vector2(565,627),13,Color("c8bde5"),0,1)
	hud.label(Zh.EQUIPMENT,Vector2(565,650),12,Paint.GOLD,0,1)
	for i in 3:
		var item_text=Zh.EMPTY
		if i<t.items.size():
			var definition=Content.get_item_def(str(t.items[i]))
			item_text=str(definition.name) if definition!=null else str(t.items[i])
		hud._btn(Rect2(565+i*88,657,82,32),"lord_item"+str(i),str(i+1)+"  "+item_text.left(6),false,11)
	hud.box(886,556,2,145,Color("48677c"))
	hud.label(Zh.ACTIVE_ABILITIES,Vector2(910,574),16,Paint.GOLD,0,2)
	var skill_names=[Zh.INSPIRE,Zh.SANCTUARY,Zh.ROYAL_COMMAND]
	for i in 3:
		var slot=i+1
		var cd=float(t.hero_cool.get("hero"+str(slot),0.0))
		var txt=skill_names[i]+("  %.1f"%cd if cd>0 else "")
		hud._btn(Rect2(905+i*114,592,106,42),"hero"+str(slot),txt,cd<=0,12)
	hud.label(Zh.HERO_HINT,Vector2(910,690),11,Paint.MUTED,0,1)
