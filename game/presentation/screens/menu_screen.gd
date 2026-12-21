extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Content=preload("res://game/content/catalog.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func title(hud):
	# Calm cover screen. All entries use the same footprint so the menu reads
	# as one deliberate vertical stack at any window size.
	for i in 18:
		hud.box(0,i*40,1280,40,Color(0.025,0.08,0.15,0.42*(1.0-float(i)/18.0)))
		hud.box(0,720-(i+1)*40,1280,40,Color(0.025,0.08,0.15,0.58*float(i)/18.0))
	var center=Vector2(420,142)
	hud.crown(center-Vector2(0,52),1.8)
	hud.banner_text(Zh.GAME_TITLE,center+Vector2(0,50),70,Color("ffe399"))
	hud.label(Zh.EN_TITLE,center+Vector2(0,88),18,Color("fff2cc"),1,4)
	hud.label(Zh.TAGLINE,center+Vector2(0,123),17,Paint.PAPER,1,4)
	var panel_rect=Rect2(675,103,390,504)
	hud.panel(panel_rect,Color("102a40e8"),Color("b98b52"))
	hud.label(Zh.MENU,Vector2(870,150),28,Paint.GOLD,1,3)
	var entries=[
		["menu_start",Zh.PLAY],
		["lan",Zh.LAN_PLAY],
		["help",Zh.GUIDE],
		["settings",Zh.SETTINGS_BUTTON],
		["credits",Zh.THANKS],
		["exit",Zh.QUIT]]
	for i in entries.size():
		hud._btn(Rect2(740,177+i* hud.sixty(),250,48),entries[i][0],entries[i][1],false,20)
	hud.label(Zh.MAP_DESCRIPTION,Vector2(870,583),14,Paint.MUTED,1,3)
	hud.label(Zh.CURRENT_HERO+Paint.R.RACE_NAMES[hud.app.race_select],Vector2(420,520),19,Paint.R.RACE_TINT[hud.app.race_select],1,3)
	hud.label(Zh.CHOOSE_MODE_HINT,Vector2(420,551),15,Paint.FOAM,1,3)
	hud.label(Zh.MOVE_HINT,Vector2(420,618),14,Paint.MUTED,1,3)

static func sixty(hud)->int:
	return 59

static func mode_select(hud):
	hud._draw_menu_backdrop(Zh.CHOOSE_MODE)
	var modes=[
		["mode0",Zh.QUICK,Zh.QUICK_DURATION,Zh.QUICK_DESCRIPTION],
		["mode1",Zh.LONG,Zh.LONG_DURATION,Zh.LONG_DESCRIPTION],
		["mode2",Zh.PRACTICE,Zh.PRACTICE_STAGE,Zh.PRACTICE_DESCRIPTION]]
	for i in modes.size():
		var y=190+i*112
		var r=Rect2(330,y,620,86)
		hud.panel(r,Color("17354bed"),Paint.GOLD if hud.hover==modes[i][0] else Paint.DIM)
		hud._btn(Rect2(r.position+Vector2(8,8),Vector2(604,70)),modes[i][0],"",false,18)
		hud.label(modes[i][1],Vector2(430,y+43),25,Paint.GOLD,1,2)
		hud.label(modes[i][2],Vector2(640,y+37),17,Paint.FOAM,1,2)
		hud.label(modes[i][3],Vector2(640,y+62),14,Paint.MUTED,1,2)
	hud._btn(Rect2(330,570,190,45),"menu_back",Zh.MAIN_MENU,false,18)
	hud.label(Zh.SELECT_TITLE,Vector2(640,656),16,Paint.FOAM,1,3)

static func setup(hud):
	hud._draw_menu_backdrop(Zh.SETUP_TITLE)
	hud.label(Zh.CHOOSE_RACE,Vector2(270,163),22,Paint.GOLD,1,3)
	for i in 4:
		var y=190+i*96
		var r=Rect2(48,y,442,82)
		var selected=hud.app.race_select==i
		hud.panel(r,Color("17354bed"),Paint.R.RACE_TINT[i] if selected else Paint.DIM)
		hud._btn(Rect2(r.position+Vector2(4,4),Vector2(434,74)),"race"+str(i),"",selected,18)
		hud.gem(Vector2(83,y+39),10,Paint.R.RACE_TINT[i])
		hud.label(Paint.R.RACE_NAMES[i],Vector2(112,y+29),21,Paint.R.RACE_TINT[i],0,2)
		var traits=Paint.R.RACE_SHORT[i].split(" · ")
		for j in traits.size():
			hud.label(traits[j],Vector2(112+j*92,y+57),13,Paint.FOAM,0,2)
		hud.label(Zh.SELECTED if selected else Zh.SELECT_RACE,Vector2(466,y+29),13,Paint.CYAN if selected else Paint.MUTED,2)
	hud._race_feature_panel()
	hud.label(Zh.ONLY_MAP+Paint.R.MAPS[0]+Zh.RANDOM_RESOURCES,Vector2(880,500),15,Paint.FOAM,1,3)
	hud._btn(Rect2(555,590,190,46),"setup_back",Zh.RETURN_MODE,false,18)
	hud._btn(Rect2(795,590,410,46),"setup_start",Zh.START_MAP+Paint.R.RACE_NAMES[hud.app.race_select],true,19)
	hud.label(Zh.TERRAIN,Vector2(880,672),14,Paint.FOAM,1,3)

static func race_feature_panel(hud):
	hud.label(Zh.FEATURES,Vector2(880,163),22,Paint.GOLD,1,3)
	var race=hud.app.race_select
	var info=Rect2(555,184,650,274)
	hud.panel(info,Color("132d42ed"),Paint.R.RACE_TINT[race])
	hud.gem(Vector2(612,226),16,Paint.R.RACE_TINT[race])
	hud.label(Paint.R.RACE_NAMES[race],Vector2(648,216),23,Paint.R.RACE_TINT[race],0,2)
	hud.label(Zh.LORD_PREFIX+Paint.R.RACE_LORDS[race],Vector2(648,243),15,Paint.PAPER,0,2)
	hud.label(Zh.CONTENT_STATUS,Vector2(610,273),15,Paint.GOLD,0,2)
	var status_text=Paint.R.RACE_PASSIVE[race] if race==0 else Zh.CLASSIC_ROSTER
	hud.label(status_text,Vector2(715,273),14,Paint.PAPER,0,2)
	hud.label(Zh.SIGNATURE_UNITS,Vector2(610,304),16,Paint.GOLD,0,2)
	var race_def=Content.RACES[race]
	var names=[]
	for unit_id in race_def.roster:
		var unit_def=Content.get_unit_def(unit_id)
		names.append(str(unit_def.name) if unit_def!=null else str(unit_id))
	for j in names.size():
		var col=j%4
		var row=int(j/4)
		hud.label(names[j],Vector2(615+col*145,329+row*28),14,Paint.FOAM,0,2)
	if race==0:
		hud.label(Zh.AGES,Vector2(610,390),14,Paint.GOLD,0,2)
		hud.label(Zh.CLASSIC_UNITS,Vector2(610,418),13,Paint.MUTED,0,2)
	else:
		hud.label(Zh.CLASSIC_NOTE,Vector2(610,390),14,Paint.GOLD,0,2)
		hud.label(Zh.MIGRATION,Vector2(610,418),13,Paint.MUTED,0,2)

static func draw_menu_backdrop(hud,title_text:String):
	for i in 18:
		hud.box(0,i*40,1280,40,Color(0.025,0.08,0.15,0.40*(1.0-float(i)/18.0)))
		hud.box(0,720-(i+1)*40,1280,40,Color(0.025,0.08,0.15,0.58*float(i)/18.0))
	hud.crown(Vector2(640,65),0.8)
	hud.label(title_text,Vector2(640,103),32,Paint.GOLD,1,3)
	hud.label(Zh.FOOTER,Vector2(640,692),14,Paint.MUTED,1,3)
