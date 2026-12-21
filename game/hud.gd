extends "res://game/paint.gd"
const Content=preload("res://game/content/catalog.gd")
var grass_icon
const AVATAR=["ui/av1","ui/av2","ui/av3","ui/av4"]
var buttons=[]
var opaque=[]
var game
var home
var hover=""
var prev=""
var hover_age=0.0
var seen:Dictionary={}
var buttons_locked=false

func reset():
	buttons.clear()
	opaque.clear()
	hover=""
	prev=""
	hover_age=0.0

func _process(dt):
	time=app.sea_time
	hover=hit(app.mouse)
	if hover!=prev:
		hover_age=0.0
		prev=hover
	hover_age+=dt

func hit(pos:Vector2)->String:
	for i in range(buttons.size()-1,-1,-1):
		if buttons[i][0].has_point(pos):return buttons[i][1]
	return ""

func blocked(p:Vector2)->bool:
	if app.modal!="" or app.screen!="battle":return true
	if hit(p)!="":return true
	for r in opaque:
		if r.has_point(p):return true
	return false

func map_point(p:Vector2)->Vector2:
	var rect=_map_box()
	return ((p-rect.get_center())/rect.size).clamp(Vector2(-0.5,-0.5),Vector2(0.5,0.5))*_map_scale()

func _add(r:Rect2,k:String)->bool:
	if buttons_locked:return false
	buttons.append([r,k])
	return r.has_point(app.mouse)

func _block(r:Rect2):
	opaque.append(r)

func _btn(r:Rect2,k:String,txt:String,chosen=false,sz=16):
	var hot=_add(r,k)
	var down=hot and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var place=r
	if down:place.position.y+=2
	var gold=chosen
	cutbox(Rect2(place.position+Vector2(0,2),r.size),EDGE,4)
	cutbox(place,Color("f6c36c") if hot or gold else Color("587889"),4)
	cutbox(place.grow(-2),Color("b67039") if gold else (Color("375a73") if hot else Color("203e55")),3)
	box(place.position.x+5,place.position.y+2,place.size.x-10,2,Color("ffffff1a"))
	label(txt,place.get_center()+Vector2(0,roundf(sz*0.33)),sz,FOAM if not gold else Color("fff1b0"),1,2)

func _draw():
	if not app:return
	buttons.clear()
	opaque.clear()
	game=app.world
	home=game.teams[game.viewer]
	buttons_locked=app.modal!=""
	if app.screen=="title":_title()
	elif app.screen=="mode_select":_mode_select()
	elif app.screen=="setup":_setup()
	else:
		if app.night_mix>0.0:box(0,0,1280,720,Color(0.09,0.08,0.34,0.38*app.night_mix))
		if app.screen=="battle":
			_world_ui()
			_top()
			_corner()
			_bottom()
			_hints()
			_messages()
			_focus_info()
			if app.modal=="":_tooltip()
		elif app.screen=="result":_results()
		elif app.screen=="finish":
			draw_rect(Rect2(0,0,1280,720),Color(1,0.89,0.62,maxf(0.0,0.38-app.after)))
			banner_text("最后一击",Vector2(640,160),48)
			label(R.LORDS[game.winner]+"  ·  "+R.NAME[game.lethal],Vector2(640,565),30,R.TINT[game.winner],1,5)
	if app.modal!="":
		buttons_locked=false
		_dialog()
	if app.error!="":
		var wid=maxf(215,TXT.get_string_size(app.error,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42)
		cutbox(Rect2(640-wid/2,508,wid,38),Color("36212cf4"),4)
		label(app.error,Vector2(640,533),18,DANGER,1,1)

func _title():
	# Calm cover screen. All entries use the same footprint so the menu reads
	# as one deliberate vertical stack at any window size.
	for i in 18:
		box(0,i*40,1280,40,Color(0.025,0.08,0.15,0.42*(1.0-float(i)/18.0)))
		box(0,720-(i+1)*40,1280,40,Color(0.025,0.08,0.15,0.58*float(i)/18.0))
	var center=Vector2(420,142)
	crown(center-Vector2(0,52),1.8)
	banner_text("最后一潮",center+Vector2(0,50),70,Color("ffe399"))
	label("THE LAST TIDE",center+Vector2(0,88),18,Color("fff2cc"),1,4)
	label("四位领主，一头巨兽。最后一击，夺得王冠。",center+Vector2(0,123),17,PAPER,1,4)
	var panel_rect=Rect2(675,103,390,504)
	panel(panel_rect,Color("102a40e8"),Color("b98b52"))
	label("主菜单",Vector2(870,150),28,GOLD,1,3)
	var entries=[
		["menu_start","开始游戏"],
		["lan","局域网联机"],
		["help","玩法指南"],
		["settings","设置"],
		["credits","鸣谢"],
		["exit","退出"]]
	for i in entries.size():
		_btn(Rect2(740,177+i* sixty(),250,48),entries[i][0],entries[i][1],false,20)
	label("方案 C · 草原主地图 Demo 0.5.2",Vector2(870,583),14,MUTED,1,3)
	label("当前领主："+R.RACE_NAMES[app.race_select],Vector2(420,520),19,R.RACE_TINT[app.race_select],1,3)
	label("进入开始游戏后选择模式与种族 · 唯一陆地地图",Vector2(420,551),15,FOAM,1,3)
	label("WASD 移镜 · 空格回城 · P 暂停",Vector2(420,618),14,MUTED,1,3)

func sixty()->int:
	return 59

func _mode_select():
	_draw_menu_backdrop("选择游戏模式")
	var modes=[
		["mode0","速战","约 4 分钟","快速验证建设、据点和尾刀"],
		["mode1","长战","约 15～25 分钟","完整经营、扩张与多阶段战争"],
		["mode2","终焉练习","直接进入最后阶段","练习蓄力、飞行和抢尾刀"]]
	for i in modes.size():
		var y=190+i*112
		var r=Rect2(330,y,620,86)
		panel(r,Color("17354bed"),GOLD if hover==modes[i][0] else DIM)
		_btn(Rect2(r.position+Vector2(8,8),Vector2(604,70)),modes[i][0],"",false,18)
		label(modes[i][1],Vector2(430,y+43),25,GOLD,1,2)
		label(modes[i][2],Vector2(640,y+37),17,FOAM,1,2)
		label(modes[i][3],Vector2(640,y+62),14,MUTED,1,2)
	_btn(Rect2(330,570,190,45),"menu_back","返回主菜单",false,18)
	label("草原地图 · 选择模式后配置种族",Vector2(640,656),16,FOAM,1,3)

func _setup():
	_draw_menu_backdrop("选择领主 · 翠绿王境")
	label("选择种族",Vector2(270,163),22,GOLD,1,3)
	for i in 4:
		var y=190+i*96
		var r=Rect2(48,y,442,82)
		var selected=app.race_select==i
		panel(r,Color("17354bed"),R.RACE_TINT[i] if selected else DIM)
		_btn(Rect2(r.position+Vector2(4,4),Vector2(434,74)),"race"+str(i),"",selected,18)
		gem(Vector2(83,y+39),10,R.RACE_TINT[i])
		label(R.RACE_NAMES[i],Vector2(112,y+29),21,R.RACE_TINT[i],0,2)
		var traits=R.RACE_SHORT[i].split(" · ")
		for j in traits.size():
			label(traits[j],Vector2(112+j*92,y+57),13,FOAM,0,2)
		label("已选择" if selected else "点击选择",Vector2(466,y+29),13,CYAN if selected else MUTED,2)
	_race_feature_panel()
	label("唯一地图 · "+R.MAPS[0]+" · 随机树林、资源与兴趣点",Vector2(880,500),15,FOAM,1,3)
	_btn(Rect2(555,590,190,46),"setup_back","返回模式",false,18)
	_btn(Rect2(795,590,410,46),"setup_start","开始对局 · "+R.RACE_NAMES[app.race_select],true,19)
	label("陆地水体、湖岸、夜战与风暴仍保留",Vector2(880,672),14,FOAM,1,3)

func _race_feature_panel():
	label("种族特色",Vector2(880,163),22,GOLD,1,3)
	var race=app.race_select
	var info=Rect2(555,184,650,274)
	panel(info,Color("132d42ed"),R.RACE_TINT[race])
	gem(Vector2(612,226),16,R.RACE_TINT[race])
	label(R.RACE_NAMES[race],Vector2(648,216),23,R.RACE_TINT[race],0,2)
	label("领主 · "+R.RACE_LORDS[race],Vector2(648,243),15,PAPER,0,2)
	label("内容状态",Vector2(610,273),15,GOLD,0,2)
	var status_text=R.RACE_PASSIVE[race] if race==0 else "经典八单位兼容战斗 · V2 迁移中"
	label(status_text,Vector2(715,273),14,PAPER,0,2)
	label("特色兵种",Vector2(610,304),16,GOLD,0,2)
	var race_def=Content.RACES[race]
	var names=[]
	for unit_id in race_def.roster:
		var unit_def=Content.get_unit_def(unit_id)
		names.append(str(unit_def.name) if unit_def!=null else str(unit_id))
	for j in names.size():
		var col=j%4
		var row=int(j/4)
		label(names[j],Vector2(615+col*145,329+row*28),14,FOAM,0,2)
	if race==0:
		label("已实现：三时代 · 四地标 · 三条科技线 · 三格装备",Vector2(610,390),14,GOLD,0,2)
		label("旧种族保留经典六单位与旧领主/科技，公共经济规则已接入",Vector2(610,418),13,MUTED,0,2)
	else:
		label("经典兼容：六个真实单位 · 旧领主 · 旧科技",Vector2(610,390),14,GOLD,0,2)
		label("完整 V2 迁移属于后续阶段",Vector2(610,418),13,MUTED,0,2)

func _draw_menu_backdrop(title_text:String):
	for i in 18:
		box(0,i*40,1280,40,Color(0.025,0.08,0.15,0.40*(1.0-float(i)/18.0)))
		box(0,720-(i+1)*40,1280,40,Color(0.025,0.08,0.15,0.58*float(i)/18.0))
	crown(Vector2(640,65),0.8)
	label(title_text,Vector2(640,103),32,GOLD,1,3)
	label("最后一潮 · 方案 C",Vector2(640,692),14,MUTED,1,3)

func _top():
	# The upper-left identity block follows the reference wireframe. Resource
	# counts live in the lower rail, leaving this area for the lord avatar and
	# the first control group.
	var hero=Rect2(14,14,190,63)
	_block(hero)
	panel(hero,Color("132d42f7"),Color("b38953"))
	_add(hero,"lord")
	crown(Vector2(39,45),0.68)
	label("领主",Vector2(63,37),14,MUTED)
	label(R.RACE_NAMES[home.race],Vector2(63,58),17,R.RACE_TINT[home.race])
	# Ctrl + number formations live next to the lord portrait. Every slot is a
	# real hit target so a recalled squad can be selected with the mouse.
	var gi=0
	for i in 10:
		if not app.groups.has(i):continue
		var n=app.groups[i].filter(func(id):return game.lookup.has(id)).size()
		if n<=0:continue
		var gx=14+(gi%5)*88
		var gy=89+int(gi/5)*46
		_btn(Rect2(gx,gy,82,40),"group"+str(i),str(i)+"  "+str(n)+"人",app.selection==app.groups[i],13)
		gi+=1
	var boss=Rect2(421,11,438,78)
	_block(boss)
	var final=game.phase==3
	panel(boss,Color("352133f7") if final else Color("132539f7"),Color("ffe089") if final else Color("ac815a"))
	_add(boss,"center")
	var y=38
	label("潮渊巨兽",Vector2(442,y),20,PAPER)
	if final:
		label("终焉",Vector2(634,y),20,DANGER,1)
	else:label("第 %d 阶段  ·  %s"%[game.phase+1,R.PHASE[game.phase]],Vector2(640,y),16,MUTED,1)
	var f=game.boss/float(game.full)
	label(("%.2f%%" if final else "%.1f%%")%(100.0*f),Vector2(839,y),17,GOLD if final else PAPER,2)
	var hp=Rect2(438,47,404,28)
	gauge(hp,clampf(f*10 if final else f,0,1),Color("fa743e") if final else Color("da4e56"))
	if not final:
		for v in [0.1,0.3,0.7]:box(hp.position.x+hp.size.x*v,hp.position.y+2,3,24,Color("40182cc7"))
	label("%d / %d"%[game.boss,game.full],hp.get_center()+Vector2(0,6),18,FOAM,1,3)
	if final:label("×10",Vector2(830,66),14,PAPER,2,2)
	# The strategic map occupies the upper-right corner by itself. Match time,
	# pause, guide, and sound controls are intentionally omitted from the battle
	# HUD according to the new wireframe.
	var map_frame=Rect2(1074,14,192,154)
	_block(map_frame)
	panel(map_frame,Color("10263bf9"),Color("866843"))
	_minimap()
	label("战略地图",Vector2(1168,28),13,GOLD,1,2)

func _corner():
	if not app.show_info or app.selection.size()>0 or app.selected!=null or app.zoom_goal<0.2:return
	var r=Rect2(14,139,263,58)
	_block(r)
	cutbox(r,Color("0c243be9"),5)
	box(14,143,3,48,GOLD)
	var goal="框选部队"
	var tip="左键拖框选中士兵，点击地图执行命令"
	if game.phase==3:
		goal="抢下最后一击"
		tip="Q 落雷   R 陨星   预判命中时机"
	elif game.meadow:
		if game.posts.any(func(s):return s.team==game.viewer):
			goal="巩固前线"
			tip="占领点周围可建塔和兵营"
		elif app.last_order=="capture":
			goal="控制据点"
			tip="留兵驻守，敌军进入时占领暂停"
		else:
			goal="夺取黄金矿场"
			tip="框选士兵，点击小地图的金色标记"
	label(goal,Vector2(30,166),16,GOLD)
	label(tip,Vector2(30,188),12,FOAM)
	_add(Rect2(234,143,34,28),"guidance")
	label("×",Vector2(251,163),18,MUTED,1)

func _map_scale()->Vector2:
	return Vector2(8192,8192)

func _map_box()->Rect2:
	return Rect2(1080,34,180,126)

func _map_pos(p:Vector2)->Vector2:
	var rect=_map_box()
	return rect.get_center()+(p/_map_scale())*rect.size

func _minimap():
	var rect=_map_box()
	if game.meadow:
		draw_texture_rect(game.field.map_texture(),rect,false)
		if not game.field.no_fog:
			# The minimap keeps the terrain legible while hiding enemy movements.
			draw_rect(rect,Color("0e2c3c3d"))
		for s in game.posts:
			var a=_map_pos(s.p)
			var live=game.vision(s.p)
			var col=R.TINT[s.team] if live and s.team>=0 else (GOLD if live and s.kind=="gold" else Color("aeb7a5"))
			if live:
				gem(a,5.4,INK)
				gem(a,4,col)
				if s.contested or s.progress>0:rim(a,Vector2.ONE*(6+sin(time*4)),DANGER,1.5)
			else:
				# Keep only a neutral outline while the point is outside current sight.
				rim(a,Vector2.ONE*4.5,Color("b8c5aeaa"),1.4)
	else:
		draw_rect(rect,Color("146078"))
		for t in game.teams:
			var p=_map_pos(t.base)
			cutbox(Rect2(p-Vector2(28,17),Vector2(56,34)),Color("70a562"),7)
	for t in game.teams:
		var center=_map_pos(t.base)
		for b in t.buildings:
			if t.id!=home.id and not game.vision(b.p):continue
			var v=_map_pos(b.p)
			box(v.x-1,v.y-1,3,3,R.FLAG[t.id])
		for u in t.people:
			if u.away or u.kind=="worker":continue
			if t.id!=home.id and not game.vision(u.p):continue
			var v=_map_pos(u.p)
			box(v.x-1,v.y-1,3,3,Color.WHITE if app.selection.has(u.id) else R.TINT[t.id])
		if t.id==home.id or game.vision(t.base):
			gem(center,6,INK)
			gem(center,4,R.TINT[t.id])
		if t.id==home.id and not t.lord.away:gem(_map_pos(t.lord.p),2,Color.WHITE)
	for m in game.monsters:
		if game.vision(m.p):gem(_map_pos(m.p),3,DANGER)
	draw_circle(rect.get_center(),6,Color("702958"))
	gem(rect.get_center(),4,Color("ffa1cb"))
	var tl=_map_pos(app.focus-Vector2(640,282)/app.lens)
	var br=_map_pos(app.focus+Vector2(640,198)/app.lens)
	var frame=Rect2(tl,br-tl).intersection(rect)
	if frame.has_area():draw_rect(frame,Color("fff6b6"),false,1.5)
	_add(rect,"map")

func _world_ui():
	if app.boxing:
		var a=(app.box_from-app.focus)*app.lens+Vector2(640,360)
		var b=Rect2(a,app.mouse-a).abs()
		draw_rect(b,Color("86efc532"))
		draw_rect(b,Color("143424c4"),false,3.0)
		draw_rect(b,Color("b1ffcf"),false,1.5)
	if not game.meadow:return
	for s in game.posts:
		var p=(s.p-app.focus)*app.lens+Vector2(640,360)
		if p.y<101 or p.y>538 or p.x<56 or p.x>1224:continue
		if app.lens>=0.24 and game.vision(s.p):continue
		var c=R.TINT[s.team] if s.team>=0 else GOLD
		var pos=p-Vector2(0,36 if app.lens>0.23 else 0)
		var width=66 if app.lens<0.18 else 104
		cutbox(Rect2(pos-Vector2(width/2,12),Vector2(width,25)),INK,4)
		gem(pos-Vector2(width/2-9,0),5,c)
		var tag={"gold":"矿场","merc":"营地","watch":"瞭望","relic":"遗迹","fort":"堡垒"}.get(str(s.get("kind","")),"据点")
		label(tag if width==66 else R.NAME.get(str(s.get("kind","")),"据点"),pos+Vector2(5,5),14,c,1)
		if s.progress>0:gauge(Rect2(pos.x-width/2,pos.y+13,width,6),s.progress,R.TINT[s.contender])
	if game.phase==0 and app.show_info and app.hints_age<40 and app.last_order!="capture":
		var target=game.posts[home.id]
		if target.team!=home.id:
			var q=Vector2(640,360)+(target.p-app.focus)*app.lens
			var safe=Rect2(50,115,1180,390)
			if not safe.has_point(q):
				var mid=Vector2(640,318)
				var delta=q-mid
				var v=mid+delta/maxf(absf(delta.x)/485,absf(delta.y)/184)
				if absf(delta.x)>absf(delta.y)*0.5:v.x=640+signf(delta.x)*383
				if v.y>472 and v.x<348:v.y=472
				var towards=delta.normalized()
				cutbox(Rect2(v-Vector2(56,15),Vector2(112,31)),Color("112234ee"))
				icon("gold",v-Vector2(36,0),20)
				label("黄金矿场",v+Vector2(9,5),15,GOLD,1)
				var arrow_at=v+towards*(24+38*absf(towards.x)+sin(time*4)*3)
				draw_colored_polygon(PackedVector2Array([arrow_at+towards*11,arrow_at+towards.orthogonal()*7,arrow_at-towards.orthogonal()*7]),GOLD)
				_add(Rect2(v-Vector2(56,15),Vector2(112,31)),"site"+str(home.id))

func _artwork(k:String,p:Vector2,tint:Color):
	if k in R.MODEL:
		var key=str(game.viewer)+"/"+R.MODEL[k]
		var img=tex(key)
		var mag=48.0/maxf(img.get_width()*0.78,img.get_height()*0.8)
		picture(key,p-Vector2(0,3),mag,tint)
		if k=="bolt":
			gem(p-Vector2(0,18),7,INK)
			gem(p-Vector2(0,18),5,CYAN)
		elif k=="beacon":gem(p-Vector2(0,15),5,GOLD)
		elif k in ["wood","market","mine","mill"]:
			icon({"wood":"wood","market":"gold","mine":"ore","mill":"food"}[k],p+Vector2(12,7),23,tint)
	elif k in R.TROOPS or Content.get_unit_def(k)!=null:
		var resolved_key:=str(k)
		var definition=Content.get_unit_def(resolved_key)
		if definition==null:
			resolved_key=game.content_id_for(home,resolved_key)
			definition=Content.get_unit_def(resolved_key)
		var runtime=game.runtime_mechanic_key(resolved_key,str(k))
		var supplied:String=str(game.unit_art_key(resolved_key))
		if supplied!="" and ResourceLoader.exists("res://art/"+supplied+".png"):
			anim(supplied,p,Vector2(192,192),0,0.52,Vector2(0.5,0.56),false,tint)
			if runtime in ["mage"] or (definition!=null and definition.role=="caster"):gem(p+Vector2(14,-9),6,Color("e3a8ff"))
			if runtime=="raider" or (definition!=null and definition.role=="cavalry"):gem(p+Vector2(13,-13),6,DANGER)
			return
		var model=str(definition.visual_key) if definition!=null else R.PERSON[runtime]
		var size=320 if runtime=="spear" else 192
		anim(str(game.viewer)+"/"+model+"_idle",p,Vector2(size,size),0,0.34 if runtime=="spear" else 0.52,Vector2(0.5,0.43 if runtime=="spear" else 0.5),false,tint)
		if runtime in ["mage"] or (definition!=null and definition.role=="caster"):gem(p+Vector2(14,-9),6,Color("e3a8ff"))
		if runtime=="raider" or (definition!=null and definition.role=="cavalry"):gem(p+Vector2(13,-13),6,DANGER)
	elif k in ["meteor","thunder","arcana"]:
		var which={"meteor":"fireball","thunder":"lightning_strike","arcana":"rune_ring"}[k]
		anim("magic/"+which,p,Vector2(64,64),4,0.80 if k=="thunder" else 1.0,Vector2(0.5,0.5),false,tint)
	elif k=="farm":
		cutbox(Rect2(p.x-22,p.y-13,44,32),Color("975537"),3)
		for dx in [-12,0,12]:
			picture("world/rice4",p+Vector2(dx,-3),1.55,tint)
	elif k=="rally":
		box(p.x-11,p.y-17,4,40,Color("c6924c"))
		box(p.x-8,p.y-15,29,17,R.FLAG[game.viewer])
		box(p.x-8,p.y-15,29,3,R.TINT[game.viewer])
		gem(p+Vector2(-10,-19),6,GOLD)
		gem(p+Vector2(4,-5),4,FOAM)
	elif k=="crown":crown(p,1.3)
	else:
		icon({"trade":"gold","wealth":"gold","navy":"ui/i6","repair":"build"}.get(k,"build"),p,37,tint)


func _card(k:String,r:Rect2,key:String,action:bool,title:String=""):
	if k.is_empty():return
	var enabled=game.can(home,k)==""
	var selected=app.placement==k or (k=="rally" and app.flag_mode)
	var cd:float=home.cool.get(k,0.0)
	var hot=_add(r,k)
	var clr=(Color("274960") if action else Color("274156")) if enabled else Color("1b3144")
	var edge=Color("48677c")
	if k=="thunder":clr=Color("1a455b") if enabled else Color("183146")
	if k=="meteor":clr=Color("5f3639") if enabled else Color("372938")
	var recommended=not game.meadow and k=="bolt" and app.show_info and not app.stats[1] and game.count(home,k)==0 and app.placement=="" and game.phase==0
	if recommended:
		edge=GOLD.lerp(Color("ef9a49"),(1.0+cos(time*4))*0.5)
		clr=Color("365564")
	if hot or selected:
		edge=GOLD
		clr=clr.lightened(0.12)
	cutbox(r,edge,4)
	cutbox(r.grow(-2),clr,3)
	var mid=r.get_center()
	var tint=Color.WHITE if enabled else Color(0.56,0.63,0.68)
	var compact=r.size.y<45
	if compact:
		gem(mid-Vector2(0,8),7,Color("87bfd0") if enabled else Color("526874"))
	else:
		if k in R.SKILLS or k in ["crown","trade","repair"]:
			gem(mid-Vector2(0,12),13,R.RACE_TINT[home.race] if enabled else Color("526874"))
			icon({"wealth":"gold","navy":"sword","arcana":"ui/i6","crown":"build","trade":"gold","repair":"build"}.get(k,"build"),mid-Vector2(0,12),27,tint)
		else:_artwork(k,mid-Vector2(0,12),tint)
	if recommended:
		var pos_tip=r.position+Vector2(67,10+3*sin(time*4))
		gem(pos_tip,6,GOLD)
		gem(pos_tip,3,INK)
	if cd>0:
		var max_cd:float={"thunder":14,"meteor":24,"verdict":120}.get(k,20)
		var h=(r.size.y-4)*clampf(cd/max_cd,0,1)
		box(r.position.x+2,r.end.y-h-2,r.size.x-4,h,Color("081a2aa0"))
		label("%.1f"%cd,mid-Vector2(0,4),18,FOAM,1,3)
	var price=game.price(home,k)
	var text=title if title!="" else (game.unit_label(home,k) if k in R.TROOPS or Content.get_unit_def(k)!=null else R.NAME.get(k,k))
	if k in R.SKILLS:text+=str(home.tech[k])
	label(text,Vector2(mid.x,r.end.y-(13 if compact else 17)),13 if compact else 15,GOLD if selected or hot else (PAPER if enabled else MUTED),1,1)
	var pos=r.position
	cutbox(Rect2(pos+Vector2(1,1),Vector2(18,17)),Color("0c2135da"),2)
	if not action:cutbox(Rect2(pos+Vector2(1,1),Vector2(35,15)),Color("0c2135ef"),2)
	label(key if action else "Alt"+key,pos+Vector2(10 if action else 18,14),13 if action else 11,GOLD if enabled else MUTED,1)
	if not action and not price.is_empty():
		var total=0
		for v in price:
			if v>0:total+=1
		var s=r.get_center().x-12*total
		for j in price.size():
			if price[j]<=0:continue
			var color=[GOLD,Color("efb58c"),Color("98d7f7"),Color("a4e68e")][j]
			if price[j]>home.res[j]:color=DANGER
			var num=str(price[j])
			var pos_x=s+10 if price[j]>9 else s+13
			var q=Vector2(pos_x-5,r.end.y-8)
			if j==0:draw_circle(q,3,color)
			elif j==1:box(q.x-4,q.y-2,8,5,color)
			elif j==2:gem(q,4,color)
			else:box(q.x-2,q.y-3,5,7,color)
			label(num,Vector2(pos_x,r.end.y-4),12,color)
			s+=24
	else:
		var sub={"rally":"插旗","thunder":"雷塔","meteor":"60 法力","verdict":"80 法力 · 120 秒"}.get(k,"")
		if k=="thunder" and game.count(home,"bolt")>0:sub="%d 伤害"%game.power(home,k)
		if game.phase==3 and k in ["thunder","meteor"] and enabled:
			sub="%d / %.1f秒"%[game.power(home,k),3.3 if k=="meteor" else game.travel(home,k)+0.9]
		if not compact and sub!="":label(sub,Vector2(mid.x,r.end.y-3),12,MUTED if k!="meteor" else GOLD,1)

func _bottom():
	# The lower HUD is split into a population/resource rail, a category tray,
	# and an isolated spell tray. The category tray starts collapsed and opens
	# only after a category is clicked.
	var lord_context=app.context_ui and app.selected!=null and app.selected.kind=="lord" and app.selection.size()==1
	var rail=Rect2(14,542,170,169)
	var tray=Rect2(190,542,1076 if lord_context else 828,169)
	var spells=Rect2(1024,542,242,169)
	_block(rail);_block(tray)
	if not lord_context:_block(spells)
	panel(rail,Color("10263bf9"),Color("866843"))
	panel(tray,Color("10263bf9"),Color("866843"))
	if not lord_context:panel(spells,Color("10263bf9"),Color("866843"))
	label("人口",Vector2(99,568),17,GOLD,1)
	label("平民 %d / %d  ·  军队 %d / %d"%[home.villagers,game.civilian_cap(home),game.army_supply(home),game.military_cap(home)],Vector2(99,588),11,FOAM,1)
	cutbox(Rect2(31,596,136,97),Color("0c243be9"),4)
	var rail_y=613
	for i in 4:
		var resource_key:String=("soul" if home.race==3 and i==3 else ["gold","wood","ore","food"][i])
		var value:int=int(floor(maxf(0.0,home.soul if resource_key=="soul" else home.res[i])))
		if resource_key=="soul":
			gem(Vector2(57,rail_y),8,Color("b487d7"))
			gem(Vector2(57,rail_y),4,Color("ead5ff"))
		else:
			icon(resource_key,Vector2(57,rail_y),25)
		label(str(value),Vector2(104,rail_y+6),18,PAPER,1,1)
		rail_y+=23
	label("魂质" if home.race==3 else "资源",Vector2(99,680),10,MUTED,1)
	var supply=game.army_supply(home)
	var limit=game.military_cap(home)
	var ratio=float(supply)/maxf(1.0,float(limit))
	var upkeep="无维持费" if ratio<=0.60 else ("维持费 15%" if ratio<=0.85 else "维持费 30%")
	label("军队供给 %d · %s"%[supply,upkeep],Vector2(99,696),10,CYAN if ratio<=0.60 else GOLD,1)
	if home.race in [0,2]:
		_btn(Rect2(25,702,67,18),"worker_auto_toggle","自动"+("开" if home.worker_auto else "关"),home.worker_auto,10)
		_btn(Rect2(95,702,70,18),"focus_next","焦点 "+str(home.labor_focus),false,9)
	var tab_count=5 if home.race==0 else 4
	var tab_hotkeys=["B","T","G","K","L"]
	var contextual_selection=app.context_ui and app.selected!=null
	if not contextual_selection:
		for i in tab_count:
			_btn(Rect2(204+145*i,550,137,30),"tab"+str(i),R.LABELS[i]+"  "+tab_hotkeys[i],app.current_tab==i and app.command_expanded,15)
	# Walls remain in the simulation compatibility layer, but they are removed
	# from the player-facing command HUD.  This guard also keeps an old save or
	# a network packet from reopening the retired wall panel.
	var contextual_building=app.selected!=null and app.selected.has("hp") and app.selected.kind!="lord" and app.selected.kind!="wall"
	if contextual_building:
		_building_info_right()
	elif not lord_context:
		label("法术",Vector2(1145,568),16,CYAN,1)
		_card("thunder",Rect2(1028,587,74,118),"Q",true,"落雷")
		_card("meteor",Rect2(1105,587,74,118),"R",true,"陨星")
		_card("verdict",Rect2(1182,587,74,118),"X",true,"裁决")
	if app.context_ui and app.selected!=null and app.selected.kind in ["camp","school"] and app.selected.team==home.id:
		_production_selection(str(app.selected.kind))
	elif app.context_ui and app.selected!=null:
		_selection()
	elif app.command_expanded:
		var n=app.card_count(app.current_tab)
		if app.current_tab==4:
			# Landmark cards are their own progression view. Age II is on the
			# left and age III is on the right, with a clear progression arrow
			# between them. They are never mixed into the normal building deck.
			label("时代 II 地标",Vector2(372,600),14,GOLD,1,2)
			label("→",Vector2(606,665),30,GOLD,1,2)
			label("时代 III 地标",Vector2(836,600),14,GOLD,1,2)
			for j in 2:
				var left_i=j
				var right_i=j+2
				var left_k=app.card(4,left_i)
				var right_k=app.card(4,right_i)
				_card(left_k,Rect2(204+j*180,612,170,88),str(left_i+1),false,app.card_label(4,left_i,left_k))
				_card(right_k,Rect2(654+j*165,612,160,88),str(right_i+1),false,app.card_label(4,right_i,right_k))
		elif app.current_tab in [0,3]:
			# Buildings and technologies can have ten cards in V2. Keep five
			# columns inside the tray so the final two cards never slide under
			# the spell panel.
			var card_width=158
			var gap=5
			for i in n:
				var col=i%5
				var row=int(i/5)
				var k=app.card(app.current_tab,i)
				_card(k,Rect2(204+col*(card_width+gap),586+row*58,card_width,55),str(i+1),false,app.card_label(app.current_tab,i,k))
		else:
			var width=96 if app.current_tab==2 else 118
			var gap=6 if app.current_tab==2 else 8
			for i in n:
				var k=app.card(app.current_tab,i)
				_card(k,Rect2(204+i*(width+gap),586,width,119),str(i+1),false,app.card_label(app.current_tab,i,k))
	if app.context_ui and not app.selection.is_empty() and not (app.selection.size()==1 and app.selected!=null and app.selected.kind=="lord"):
		for i in 3:_btn(Rect2(730+i*96,606,90,40),"stance"+str(i),R.STANCES[i],app.selected.stance==i,14)
		_btn(Rect2(730,654,90,41),"halt","停止",false,14)
		_btn(Rect2(826,654,90,41),"to_boss","攻打巨兽",false,14)
		_btn(Rect2(922,654,90,41),"next_post","附近据点",false,14)
	if app.placement!="" or app.flag_mode:
		# Wall placement is retired from the UI.  Keep the simulation command
		# available for compatibility tests, while never drawing its old hint.
		if app.placement=="wall":return
		var text="左键插旗   ·   右键取消" if app.flag_mode else ("建造"+R.NAME[app.placement]+"   /   左键放置   Shift 连建   右键取消")
		if app.placement!="" and not blocked(app.mouse) and app.site_issue!="":
			text=app.site_issue+"   ·   右键取消"
		elif app.placement=="bolt":
			var p=game.spot(game.viewer,app.build_tile())
			text="雷塔   /   蓄力 0.9 秒 + 飞行 %.2f 秒    右键取消"%game._flight(p-Vector2(0,124))
		cutbox(Rect2(407,512,465,36),Color("102539ef"),4)
		label(text,Vector2(640,536),16,PAPER,1)
	# Formation slots are shown beside the lord portrait in _top(). Keeping the
	# lower command rail clear gives the building, troop and technology cards
	# their full width.

func _building_info_right():
	var o=app.selected
	if o.kind=="wall":return
	var unit_def=Content.get_unit_def(str(o.get("content_id","")))
	var is_unit=unit_def!=null or (o.has("content_id") and o.kind not in ["lord","worker"])
	var title=game.unit_label(home,str(o.get("content_id",o.kind))) if is_unit else R.NAME.get(o.kind,o.kind)
	label(title,Vector2(1145,568),16,GOLD,1)
	var line1=""
	var line2=""
	var line3=""
	if o.kind in R.ALL_LANDMARK_KEYS:
		var definition=Content.get_landmark_def(o.kind)
		line1="时代 %d 地标"%int(definition.age) if definition!=null else "地标建筑"
		line2=str(definition.effect) if definition!=null else ""
		line3="施工中" if o.build<1.0 else "功能已启用"
	elif is_unit:
		var stats=game.unit_stats(o)
		line1=Content.unit_description(str(o.get("content_id","")))
		if line1=="":line1=R.TIP.get(o.kind,"战斗单位，拥有独立的攻击和防御属性。")
		line2="攻击 %d · 射程 %d · 移速 %d"%[stats[1],stats[2],stats[4]]
		line3="供给 %d"%int(unit_def.supply) if unit_def!=null else ""
	elif o.kind=="farm":
		line1="粮食产出  %d / 分钟"%game.farm_food_per_minute(home,o)
		line2="农民在此采集粮食"
		line3="磨坊范围内每座农田额外 +6 / 分钟"
	elif o.kind=="mill":
		line1="食物资源点"
		line2="附近农田额外 +6 粮食 / 分钟"
		line3="农民把粮食存放在磨坊"
	elif o.kind=="wood":
		line1="木材资源点"
		line2="农民从附近树林采集木材"
		line3="木材在这里交付存放"
	elif o.kind=="mine":
		line1="矿石资源点"
		line2="农民从附近矿脉采集矿石"
		line3="矿石在这里交付存放"
	elif o.kind=="worker":
		line1="自动采集、搬运、施工与修缮"
		line2="当前工作："+(["木材","矿石","粮食","金币"][clampi(int(o.get("labor",0)),0,3)])
		line3=""
	else:
		line1=R.TIP.get(o.kind,"")
		line2=""
		line3=""
	var lines=[line1,line2,line3]
	var y=603
	for line in lines:
		if line!="":
			label(line.left(18),Vector2(1037,y),13,PAPER if y==603 else MUTED,0,0)
			y+=25
	if o.has("hp"):
		gauge(Rect2(1037,681,190,9),clampf(float(o.hp)/maxf(1.0,float(o.max)),0,1),R.TINT[o.team])
		label("生命 %d / %d"%[o.hp,o.max],Vector2(1132,704),11,FOAM,1)

func _camp_selection():
	_production_selection("camp")

func _production_selection(building_kind:String):
	var o=app.selected
	var academy:=building_kind=="school"
	label(("魔法学院" if academy else "兵营")+" · 训练部队",Vector2(215,550),18,GOLD,0)
	label("生命 %d / %d"%[o.hp,o.max],Vector2(1018,550),13,FOAM,2)
	var roster:Array=game.roster_for_building(home,building_kind)
	# Show every unit that belongs to this production building in one compact row.
	# The cards stay inside the command rail and leave the detail column clear.
	var card_width:=96.0
	var gap:=4.0
	for i in roster.size():
		var card_x:=204.0+i*(card_width+gap)
		var title=game.session.view.production_card(home.id,roster[i]).name if roster[i]=="human_spearman" else game.unit_label(home,roster[i])
		_card(roster[i],Rect2(card_x,586,card_width,78),str(i+1),true,title)
	var queue=[]
	for tr in home.trains:
		queue.append("生产 "+game.unit_label(home,str(tr.get("role","sword")))+" %.1f秒"%float(tr.get("remain",0.0)))
	for item in home.train_queue:
		queue.append("等待 "+game.unit_label(home,str(item.get("role","sword"))))
	label("生产队列 %d / 8 · 点击条目取消"%queue.size(),Vector2(215,677),13,CYAN,0)
	for i in mini(queue.size(),8):
		var col=i%4
		var row=int(i/4)
		_btn(Rect2(204+col*205,682+row*18,198,16),"cancel_train"+str(i),queue[i].left(27),false,10)

func _selection():
	var o=app.selected
	if o!=null and o.kind=="wall":return
	var count=app.selection.size()
	# Lords own the full lower panel. Return before the generic unit row is
	# drawn, otherwise the old name/status line overlaps the lord identity card.
	if count==1 and o!=null and o.kind=="lord":
		_hero_panel(o,home)
		return
	if count==0:
		var faction=R.LORDS[o.team] if o.team>=0 else "中立"
		var colour=R.TINT[o.team] if o.team>=0 else GOLD
		var object_kind=str(o.get("kind",""))
		label(R.NAME.get(object_kind,object_kind if object_kind!="" else "目标")+"   ·   "+faction,Vector2(217,628),19,colour)
		if o.has("poi"):
			label(R.BENEFIT.get(object_kind,"暂无据点效果"),Vector2(217,656),16,PAPER)
			var desc="选择士兵执行占领" if o.team!=home.id else "已控制  ·  可在附近建设"
			if o.contested:desc="双方交战，占领暂停"
			elif o.contender>=0:desc=R.LORDS[o.contender]+"正在占领   %d%%"%int(o.progress*100)
			label(desc,Vector2(217,685),15,MUTED)
			gauge(Rect2(504,670,207,14),o.progress if o.contender>=0 else (1.0 if o.team>=0 else 0.0),colour)
		elif o.has("hp"):
			gauge(Rect2(216,648,219,13),float(o.hp)/o.max,colour)
			label("生命  %d / %d"%[o.hp,o.max],Vector2(455,660),16,PAPER)
			var desc=R.TIP.get(o.kind,"")
			if o.kind=="hall":
				desc="大厅等级 %d   ·   K 打开科技与升级"%game.teams[o.team].level
			if o.kind=="worker":desc="自动采集、搬运、施工与修缮"
			if o.kind=="bolt":desc="落雷命中预计 %.2f 秒"%(0.9+game._flight(o.p-Vector2(0,124)))
			label(desc.left(32),Vector2(218,688),15,MUTED)
		else:label("人类与兽族每 8 秒自动补充劳动力，精灵与亡灵无需农民",Vector2(217,664),15,PAPER)
		return
	var msg=game.unit_label(home,str(o.get("content_id",o.kind))) if count==1 else "编队 %d 人"%count
	if count==1 and o.kind=="lord":msg=R.RACE_LORDS[o.get("race",home.race)]
	label(msg,Vector2(213,633),18,R.TINT[home.id])
	var cmd={"idle":"巡逻","march":"行军","capture":"占领","attack":"集火","follow":"跟随","boss":"讨伐","hold":"驻守"}.get(o.cmd,"待命")
	label(cmd,Vector2(213,661),15,MUTED)
	_btn(Rect2(207,669,97,27),"focus_group","定位",false,14)
	if count==1:
		var hp=float(o.hp)/o.max
		gauge(Rect2(322,617,205,15),hp,Color("62d6a1"))
		label("%d / %d"%[o.hp,o.max],Vector2(544,630),16,FOAM)
		var stats=game.unit_stats(o)
		var atk_tags="、".join(o.get("attack_tags",[]))
		var def_tags="、".join(o.get("defense_tags",[]))
		label("攻击 %d    射程 %d    移速 %d"%[stats[1],stats[2],stats[4]],Vector2(321,657),16,PAPER)
		label("攻击标签：%s   防御标签：%s"%[atk_tags if atk_tags!="" else "基础",def_tags if def_tags!="" else "基础"],Vector2(321,678),13,R.RACE_TINT[o.get("race",home.race)],0,2)
		var unit_def=Content.get_unit_def(str(o.get("content_id","")))
		if unit_def!=null:
			label("供给 %d · 时代 %d · 签名 %s"%[int(unit_def.supply),int(unit_def.age),str(unit_def.signature)],Vector2(321,698),12,FOAM,0,2)
		return
	for i in mini(count,18):
		var v=game.lookup.get(app.selection[i])
		if v==null:continue
		var p=Vector2(318+(i%9)*46,605+int(i/9)*46)
		var rect=Rect2(p,Vector2(43,44))
		var hot=_add(rect,"portrait"+str(v.id))
		cutbox(rect,GOLD if hot else DIM,3)
		cutbox(rect.grow(-2),Color("243f53"),2)
		if v.kind=="lord":crown(p+Vector2(21,22),0.95)
		else:
			var content_id:=str(v.get("content_id",""))
			if content_id=="":content_id=game.content_id_for(home,str(v.kind))
			var supplied:String=str(game.unit_art_key(content_id if content_id!="" else str(v.kind)))
			if supplied!="" and ResourceLoader.exists("res://art/"+supplied+".png"):
				anim(supplied,p+Vector2(21,19),Vector2(43,43),0,0.39,Vector2(0.5,0.56))
			else:
				var definition=Content.get_unit_def(content_id)
				var model=str(definition.visual_key) if definition!=null else R.PERSON.get(v.kind,"warrior")
				anim(str(home.id)+"/"+model+"_idle",p+Vector2(21,19),Vector2(192,192),0,0.39,Vector2(0.5,0.5))
			var runtime=game.runtime_mechanic_key(content_id,str(v.kind))
			if runtime in ["mage","monk"]:gem(p+Vector2(30,10),4,CYAN)
			if runtime in ["raider","spear"]:gem(p+Vector2(30,10),4,DANGER)
		gauge(Rect2(p.x+3,p.y+35,37,7),float(v.hp)/v.max,Color("78d997"))
	if count<=9:label("Ctrl + 数字保存编组",Vector2(320,683),15,MUTED)

func _hero_panel(o:Dictionary,t:Dictionary):
	# The selected lord uses the full lower rail. Four fixed columns keep the
	# identity, growth, equipment and skill controls from colliding at narrow
	# resolutions.
	var full_name:=str(R.RACE_LORDS[t.race])
	_add(Rect2(208,554,315,30),"lord_name")
	var short_name:=full_name.left(6)+"…" if full_name.length()>7 else full_name
	crown(Vector2(235,585),0.72)
	label(short_name,Vector2(270,578),19,R.RACE_TINT[t.race],0,2,INK,225)
	label("等级 %d"%t.hero_level,Vector2(270,603),15,GOLD,0,1)
	label("生命",Vector2(270,625),12,MUTED,0,1)
	gauge(Rect2(310,615,160,12),float(o.hp)/maxf(1.0,o.max),Color("62d6a1"))
	label("%d / %d"%[o.hp,o.max],Vector2(486,625),13,FOAM,2,1)
	label("攻击 %d    射程 %d    移速 %d"%[game.unit_stats(o)[1],game.unit_stats(o)[2],game.unit_stats(o)[4]],Vector2(215,650),14,PAPER,0,1)
	label("攻击类型：基础   护甲类型：基础",Vector2(215,674),12,Color("c8bde5"),0,1)
	_btn(Rect2(215,686,88,22),"focus_group","定位",false,12)
	var cmd={"idle":"巡逻","march":"行军","capture":"占领","attack":"集火","follow":"跟随","boss":"讨伐","hold":"驻守"}.get(o.cmd,"待命")
	label(cmd,Vector2(316,702),12,MUTED,0,1)
	box(532,556,2,145,Color("48677c"))
	var xp=float(t.hero_xp)/maxf(1.0,t.hero_level*100.0)
	label("领主成长",Vector2(565,574),16,GOLD,0,2)
	label("等级 %d"%t.hero_level,Vector2(565,598),14,PAPER,0,1)
	gauge(Rect2(640,588,205,13),xp,Color("e8b85d"))
	label("经验 %d / %d"%[t.hero_xp,t.hero_level*100],Vector2(845,599),13,FOAM,2,1)
	label("被动·光环",Vector2(565,625),13,Color("c8bde5"),0,1)
	label("装备",Vector2(565,650),12,GOLD,0,1)
	for i in 3:
		var item_text="空位"
		if i<t.items.size():
			var definition=Content.get_item_def(str(t.items[i]))
			item_text=str(definition.name) if definition!=null else str(t.items[i])
		_btn(Rect2(565+i*88,657,82,32),"lord_item"+str(i),str(i+1)+"  "+item_text.left(6),false,11)
	box(886,556,2,145,Color("48677c"))
	label("主动技能",Vector2(910,574),16,GOLD,0,2)
	var skill_names=["Q 鼓舞","W 圣盾","E 王者号令"]
	for i in 3:
		var slot=i+1
		var cd=float(t.hero_cool.get("hero"+str(slot),0.0))
		var txt=skill_names[i]+("  %.1f"%cd if cd>0 else "")
		_btn(Rect2(905+i*114,592,106,42),"hero"+str(slot),txt,cd<=0,12)
	label("点击技能释放 · 悬停查看完整名称",Vector2(910,690),11,MUTED,0,1)


func _hints():
	var actions=[]
	for t in game.teams:
		if t.cast!=null:actions.append([t.cast.end-game.elapsed,t.id,t.cast.kind,t.cast.power])
	for s in game.shots:
		if s.kind in ["thunder","meteor"]:actions.append([s.eta-game.elapsed,s.team,s.kind,s.pow])
	actions.sort_custom(func(a,b):return a[0]<b[0])
	var row=0
	if app.connected:
		var online=0
		for id in 4:
			if game.is_player(id):online+=1
		var status="等待房主同步…" if app.lag_warning>0.65 else "联机 · "+R.LORDS[game.viewer]+"   %d 位玩家"%online
		cutbox(Rect2(1059,516,205,32),Color("10283dea"))
		label(status,Vector2(1162,537),15,R.TINT[game.viewer],1)
	if not actions.is_empty() and app.lens>0.13:
		for e in actions:
			var p=Vector2(478,96+row*25)
			cutbox(Rect2(p,Vector2(324,23)),Color("0d2037e1"),3)
			gem(p+Vector2(13,11),5,R.TINT[e[1]])
			label(R.LORDS[e[1]]+" · "+R.NAME[e[2]],p+Vector2(26,17),15,R.TINT[e[1]])
			label("%d 伤害"%e[3],p+Vector2(219,17),15,PAPER,2)
			label("%.2f 秒"%maxf(0.0,e[0]),p+Vector2(309,17),15,FOAM,2)
			row+=1
			if row>=5:break
	if app.placement=="" and not app.flag_mode and app.show_info and app.groups.is_empty() and app.selected==null and app.hints_age<45 and game.phase!=3 and app.lens>0.22:
		var p=Vector2(20,522)
		cutbox(Rect2(p.x-4,p.y-17,269,28),Color("0a1d35cb"))
		label("WASD 移镜    空格回城    滚轮缩放",p+Vector2(7,2),14,PAPER,0,1)

func _messages():
	if game.meadow and app.lens<0.096:return
	var y=186 if app.show_info else 107
	if app.selected!=null:return
	for n in game.notices.slice(0,3):
		var col=R.TINT[n.team] if n.team>=0 else PAPER
		var a=clampf(4.0-n.age,0,1)
		var w=TXT.get_string_size(n.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		cutbox(Rect2(17,y-10,w+23,27),Color(0.04,0.13,0.20,a*0.83),3)
		label(n.text,Vector2(28,y+9),15,Color(col,a))
		y+=30

func _focus_info():
	var b=app.selected
	if b!=null and b.kind=="camp" and b.team==game.viewer and app.context_ui and not app.selected.has("hp"):
		var info="点击空地设置新兵集结点 · 队列 %d"%home.train_queue.size()
		for tr in home.trains:
			if tr.get("u",{}).get("site",null)!=null and tr.u.site.get("id",-1)==b.id:info="训练 "+R.race_unit_name(home.race,tr.role)+"    %.1f 秒"%tr.remain
		cutbox(Rect2(206,514,305,34),Color("112b40ed"))
		label(info,Vector2(219,537),16,PAPER)

func _tooltip():
	if hover_age<0.30 or hover=="" or not app.tooltips:return
	var k=hover
	if k in ["wall","gate","gate_toggle","gate_auto"]:return
	var title=""
	var detail=""
	var extra=""
	var issue=""
	if k=="lord_name":
		title=R.RACE_LORDS[home.race]
		detail="领袖身份与当前等级"
	elif k.begins_with("lord_item"):
		var slot=int(k.right(1))
		title="装备槽 %d"%(slot+1)
		var item_def=Content.get_item_def(str(home.items[slot])) if slot<home.items.size() else null
		detail="空装备槽" if item_def==null else str(item_def.effect)
	elif k.begins_with("cancel_train"):
		title="取消生产"
		detail="点击取消这条训练订单并退还全部费用。"
	elif k=="human_spearman":
		var card=game.session.view.production_card(home.id,k)
		title=card.name
		detail=card.description
		extra=R.cost_text(card.cost)+"    训练 %d 秒"%card.time
		issue=card.issue
	elif R.TIP.has(k):
		title=R.NAME[k]
		detail=R.TIP[k]
		if game.meadow:detail=R.GRASS_TIP.get(k,detail)
		extra=R.cost_text(game.price(home,k))
		if k=="thunder":extra="伤害 %d    蓄力 0.9 秒    飞行 %.2f 秒"%[game.power(home,k),game.travel(home,k)]
		if k=="meteor":extra="伤害 %d    预计 3.3 秒后命中"%game.power(home,k)
		issue=game.can(home,k)
	elif k in ["less","more"]:
		title="派兵人数上限"
		detail="调整编队的队形与驻守行为。"
	elif k.begins_with("res"):
		var i=int(k.right(1))
		title=R.RESOURCE[i]+"   "+str(int(floor(maxf(0.0,home.res[i]))))
		detail=["用于训练、研究和市场交易。符合条件的金币收入会扣除维持费。","建造所需。建造伐木场可提高产量。","升级、雷塔和研究所需。建造矿场可提高产量。","只作为单位、建筑和自动劳动力的生产费用。"][i]
	elif k in ["home","map","center","pause","mute","guidance"]:
		title={"home":"返回主城 · 空格","map":"点击或拖动小地图","center":"聚焦潮渊巨兽 · C","pause":"暂停对局 · P","mute":"声音开关 · M","guidance":"关闭引导"}[k]
		if k=="map":detail="左键移动镜头，点击地图定位。"
		if k=="center":detail="巨兽的生命值首次归零时，完成最后一击的领主获胜。"
		if k=="guidance":detail="暂停后在设置中可以重新开启。"
		if app.connected and k=="pause":title="联机菜单（战斗继续）"
	else:return
	var chunks=[]
	while detail.length()>0:
		var cut_at=detail.length()
		while cut_at>1 and TXT.get_string_size(detail.left(cut_at),HORIZONTAL_ALIGNMENT_LEFT,-1,15).x>337:cut_at-=1
		if cut_at<detail.length():
			for at in range(cut_at-1,10,-1):
				if detail[at] in ["。","，","、","！","？"]:
					cut_at=at+1
					break
			while cut_at>1 and (detail[cut_at] in ["。","，","！","？","、"] or detail.length()-cut_at<3):cut_at-=1
		chunks.append(detail.left(cut_at))
		detail=detail.substr(cut_at).strip_edges()
	var h=54+chunks.size()*22+(22 if extra!="" else 0)+(22 if issue!="" else 0)
	var x=clampf(app.mouse.x-122,10,899)
	var y=550-h if app.mouse.y>400 else app.mouse.y+24
	var p=Vector2(x,y)
	panel(Rect2(p,Vector2(372,h)),Color("112639fa"),Color("a07b4a"))
	label(title,p+Vector2(17,32),18,GOLD)
	var j=0
	for s in chunks:
		label(s,p+Vector2(17,57+22*j),15,PAPER)
		j+=1
	if extra!="":
		label(extra,p+Vector2(17,57+j*22),15,CYAN)
		j+=1
	if issue!="":label(issue,p+Vector2(17,57+j*22),15,DANGER)


func _dialog():
	var m=app.modal
	box(0,0,1280,720,Color("061226bd"))
	if m in ["lan","lobby"]:
		_lan_dialog(m)
		return
	var names={"pause":"联机菜单" if app.connected else "暂  停","confirm":"返回主菜单","settings":"设  置","help":"领 主 手 册","credits":"鸣  谢"}
	var width=710 if m in ["help","credits"] else 480
	var h=492 if m in ["help","credits","settings"] else (302 if m=="confirm" else 410)
	var r=Rect2(640-width/2,360-h/2,width,h)
	panel(r,Color("142e43"),Color("be9054"))
	var top=r.position.y
	label(names.get(m,""),Vector2(640,top+54),30,GOLD,1,3)
	for d in [-1,1]:gem(Vector2(640+144*d,top+43),6,Color("d59750"))
	box(r.position.x+24,top+75,r.size.x-48,2,DIM)
	match m:
		"pause":
			label("其他领主仍在行动，战斗继续" if app.connected else R.MODES[game.mode]+"   ·   "+R.clock(game.elapsed),Vector2(640,top+108),17,MUTED,1)
			var keys=["close","help","settings","title"]
			for i in 4:_btn(Rect2(492,top+135+i*59,296,46),keys[i],["继续战斗   P","玩法指南","设置","返回主菜单"][i],i==0,19)
		"confirm":
			var question="当前对局进度将丢失。"
			if app.connected:question="房主退出将结束所有人的对局。" if app.lan.host else "退出后你的领地将由电脑接管。"
			label(question,Vector2(640,top+131),20,PAPER,1)
			_btn(Rect2(457,top+190,172,49),"close","继续对局",true,18)
			_btn(Rect2(651,top+190,172,49),"leave","结束对局",false,18)
		"settings":
			var rows=[
				["mute","游戏声音   M",app.audio.on],["music","战场配乐",app.audio.music_on],
				["guidance","入门提示",app.show_info],["edge","屏幕边缘移镜",app.edge_scroll],
				["hints","悬停说明",app.tooltips],["fullscreen","全屏显示   F11",DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN]
			]
			for i in rows.size():
				var y=top+96+i*48
				label(rows[i][1],Vector2(451,y+23),18,PAPER)
				_btn(Rect2(727,y,95,32),rows[i][0],"开" if rows[i][2] else "关",rows[i][2],16)
			_btn(Rect2(558,top+417,164,40),"close","返回")
		"help":
			var sections=[
				[["移动镜头","WASD 移镜，空格回主城。滚轮缩放，鼠标中键拖动。"],
				["贴边滚屏","鼠标移到战场边框可滚动视角，HUD 区域不会触发。"],
				["鼠标选兵","左键拖框同时选中领主和士兵。Shift 加减选择。"],
				["下达命令","右键空地移动、敌军集火或占领据点。Ctrl + 数字编组，P 暂停。"]],
				[["自由建设","B 领地，T 军事，G 练兵，K 科技，L 地标。点卡片或按 Alt + 1～6。"],
				["自动生产","左键放置，Shift 连建，右键取消。居民自动施工、搬运和修理。"],
				["训练与集结","选兵营后点击兵种训练，右键空地指定新兵集结点。领主提供 25% 伤害加成。"]],
				[["抢占据点","框选士兵后右键据点或小地图标记。单兵 15 秒，三人只需 5 秒。"],
				["争夺领地","敌我双方同时在场会暂停占领。占领后可在周边建设前线基地。"],
				["战争迷雾","主城、军队和瞭望塔提供视野，夜间视野缩小。小地图仅显示已探索区域，C 巨兽。"],
				["巨兽与尾刀","草地右键巨兽围攻。Q 落雷，R 陨星，X 终潮裁决，尾刀获胜。"]]
			]
			var page=app.help_page
			for i in 3:
				_btn(Rect2(319+218*i,top+92,205,34),"guide"+str(i),["选兵与视角","建设与训练","占领与决战"][i],i==page)

			for i in 4:
				var it=sections[page][i]
				label(it[0],Vector2(324,top+164+i*62),18,CYAN)
				label(it[1],Vector2(324,top+190+i*62),16,PAPER)
			_btn(Rect2(550,top+424,180,39),"close","知道了")
		"credits":
			var lines=[
				["城镇、居民与草地","Pixel Frog   ·   Tiny Swords"],["骑马领主","Onfe   ·   Horse Sprite With Rider"],
				["巨兽与潮怪","larchrow   ·   Boss Monsters"],
				["作物与法术","Willosuna    /    Mira Forge"],["中文像素字体","TakWolf   ·   Fusion Pixel Font"],
				["游戏引擎","Godot Engine   ·   godotengine.org/license"]
			]
			for i in lines.size():
				label(lines[i][0],Vector2(332,top+117+40*i),16,MUTED)
				label(lines[i][1],Vector2(517,top+117+40*i),16,PAPER)
			label("音乐与音效为本次试玩制作。素材许可随游戏附带。",Vector2(640,top+392),15,MUTED,1)
			_btn(Rect2(558,top+423,164,40),"close","返回")

func _results():
	box(0,0,1280,720,Color("04142bc9"))
	var win=game.winner
	var f=game.teams[win]
	panel(Rect2(230,54,820,612),Color("122b40fa"),Color("b49056"))
	crown(Vector2(640,109),1.72)
	banner_text(R.LORDS[win]+"加冕" if win==game.viewer else R.LORDS[win]+"夺冠",Vector2(640,176),43,GOLD if win==game.viewer else R.TINT[win])
	var last=game.logbook[0]
	label("%s的%s打掉最后 %d 点生命   ·   %s 结束战斗"%[R.LORDS[win],R.NAME[game.lethal],last.amount,R.clock(game.elapsed)],Vector2(640,216),19,PAPER,1)
	box(268,238,744,2,DIM)
	label("最后的交锋",Vector2(275,278),20,GOLD)
	label("累计伤害",Vector2(743,278),20,GOLD)
	var logs=game.logbook.slice(0,6)
	logs.reverse()
	for i in logs.size():
		var e=logs[i]
		var y=318+i*36
		if e.hp==0:cutbox(Rect2(266,y-24,435,34),Color("533f33"))
		var clock_s="%02d:%05.2f"%[int(e.when/60.0),fmod(e.when,60.0)]
		label(clock_s,Vector2(276,y),16,MUTED)
		label(R.LORDS[e.team],Vector2(373,y),17,R.TINT[e.team])
		label(R.NAME[e.kind],Vector2(433,y),16,PAPER)
		label("−%d"%e.amount,Vector2(581,y),16,PAPER,2)
		label("余 %d"%e.hp if e.hp>0 else "终结",Vector2(684,y),16,GOLD if e.hp==0 else MUTED,2)
	var total=game.opening_hp
	for i in 4:
		var t=game.teams[i]
		var y=318+i*48
		label(R.LORDS[i],Vector2(744,y),16,R.TINT[i])
		label(str(t.score),Vector2(910,y),16,FOAM,2)
		label("%.1f%%"%(100.0*t.score/total),Vector2(1005,y),16,MUTED,2)
		gauge(Rect2(744,y+8,260,9),float(t.score)/total,R.TINT[i])
	label("本局建成 %d 座建筑，击退 %d 只中央巨兽爪牙，最高单击 %d 伤害。"%[home.jobs_done,home.kills,home.best],Vector2(640,552),16,MUTED,1)
	_btn(Rect2(357,584,184,48),"again","单人再战" if app.connected else "再战一局",true,19)
	_btn(Rect2(548,584,184,48),"start2","终焉练习",false,19)
	_btn(Rect2(739,584,184,48),"title","返回主菜单",false,19)

func _lan_dialog(m:String):
	var room=app.lan
	panel(Rect2(330,118,620,484),Color("142e43"),Color("be9054"))
	var waiting=room.status=="connecting"
	label("局域网对战" if m=="lan" else "领主集结",Vector2(640,172),28,GOLD,1,3)
	for d in [-1,1]:gem(Vector2(640+125*d,162),6,GOLD)
	box(358,194,564,2,DIM)
	if m=="lan":
		if waiting:
			label("正在连接房主…",Vector2(640,326),22,CYAN,1)
			label(app.ip_input,Vector2(640,373),19,FOAM,1)
			_btn(Rect2(552,526,176,43),"lan_cancel","取消连接")
			return
		label("创建房间",Vector2(373,237),20,CYAN)
		label("同一局域网的好友可通过这个地址加入",Vector2(373,266),15,MUTED)
		var addr=app.addresses[app.address_index] if not app.addresses.is_empty() else "127.0.0.1"
		_btn(Rect2(373,280,321,42),"lan_address",addr+("    切换" if app.addresses.size()>1 else ""),false,17)
		_btn(Rect2(713,280,192,42),"lan_create","创建房间",true,18)
		box(373,345,532,2,DIM)
		label("加入好友",Vector2(373,382),20,CYAN)
		label("直接键入房主的 IPv4 地址，或按 Ctrl + V 粘贴",Vector2(373,411),15,MUTED)
		cutbox(Rect2(373,426,321,43),DIM)
		cutbox(Rect2(375,428,317,39),EDGE)
		var text=app.ip_input+("_" if int(time*2)%2==0 else "")
		label(text,Vector2(390,455),20,FOAM)
		_btn(Rect2(644,432,42,30),"lan_clear","清空",false,14)
		_btn(Rect2(713,426,192,43),"lan_join","加入房间",false,18)
		label(app.net_error if app.net_error!="" else "仅限可信局域网  ·  固定端口 TCP 24931",Vector2(640,501),16,DANGER if app.net_error!="" else MUTED,1)
		_btn(Rect2(556,533,168,40),"close","返回")
	else:
		label(R.MAPS[room.map_id]+"   ·   房主地址    "+room.ip,Vector2(640,226),17,CYAN,1)
		for i in 4:
			var p=Vector2(374+(i%2)*274,247+int(i/2)*63)
			var live=room.mask&(1<<i)!=0
			cutbox(Rect2(p,Vector2(259,53)),Color("22455b") if live else Color("10263d"))
			gem(p+Vector2(21,26),7,R.TINT[i])
			label(R.LORDS[i],p+Vector2(39,33),18,R.TINT[i])
			var tag="房主" if i==0 else ("玩家" if live else "电脑补位")
			if i==room.slot:tag+=" · 你"
			label(tag,p+Vector2(238,33),16,FOAM if live else MUTED,2)
		for i in 3:
			var hot=room.mode_selected==i
			_btn(Rect2(374+i*181,392,170,42),"lan_mode"+str(i),R.MODES[i],hot,17)
		var tip="房主选择模式并开始，空位将由电脑补齐" if room.host else "等待房主开始对局"
		label(tip,Vector2(640,473),17,MUTED,1)
		if room.host:
			_btn(Rect2(430,518,194,47),"lan_play","开始对战",true,18)
			_btn(Rect2(655,518,194,47),"lan_cancel","关闭房间",false,18)
		else:_btn(Rect2(550,518,180,47),"lan_cancel","离开房间",false,18)

# Forecast includes only attacks already in flight. The rows at the top of the
# The screen also includes interruptible spell charges so the final hit remains readable.

func _chart():
	# Strategic side panels were removed. Positioning and commands now use the
	# compact minimap and the normal world view only.
	return
