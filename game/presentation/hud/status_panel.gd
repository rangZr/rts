extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func top(hud):
	# The upper-left identity block follows the reference wireframe. Resource
	# counts live in the lower rail, leaving this area for the lord avatar and
	# the first control group.
	var hero=Rect2(14,14,190,63)
	hud._block(hero)
	hud.panel(hero,Color("132d42f7"),Color("b38953"))
	hud._add(hero,"lord")
	hud.crown(Vector2(39,45),0.68)
	hud.label(Zh.LORD,Vector2(63,37),14,Paint.MUTED)
	hud.label(Paint.R.RACE_NAMES[hud.home.race],Vector2(63,58),17,Paint.R.RACE_TINT[hud.home.race])
	# Ctrl + number formations live next to the lord portrait. Every slot is a
	# real hit target so a recalled squad can be selected with the mouse.
	var gi=0
	for i in 10:
		if not hud.app.groups.has(i):continue
		var n=hud.app.groups[i].filter(func(id):return hud.game.lookup.has(id)).size()
		if n<=0:continue
		var gx=14+(gi%5)*88
		var gy=89+int(gi/5)*46
		hud._btn(Rect2(gx,gy,82,40),"group"+str(i),str(i)+"  "+str(n)+Zh.PEOPLE,hud.app.selection==hud.app.groups[i],13)
		gi+=1
	var boss=Rect2(421,11,438,78)
	hud._block(boss)
	var final=hud.game.phase==3
	hud.panel(boss,Color("352133f7") if final else Color("132539f7"),Color("ffe089") if final else Color("ac815a"))
	hud._add(boss,"center")
	var y=38
	hud.label(Zh.BOSS,Vector2(442,y),20,Paint.PAPER)
	if final:
		hud.label(Zh.FINAL,Vector2(634,y),20,Paint.DANGER,1)
	else:hud.label(Zh.PHASE%[hud.game.phase+1,Paint.R.PHASE[hud.game.phase]],Vector2(640,y),16,Paint.MUTED,1)
	var f=hud.game.boss/float(hud.game.full)
	hud.label(("%.2f%%" if final else "%.1f%%")%(100.0*f),Vector2(839,y),17,Paint.GOLD if final else Paint.PAPER,2)
	var hp=Rect2(438,47,404,28)
	hud.gauge(hp,clampf(f*10 if final else f,0,1),Color("fa743e") if final else Color("da4e56"))
	if not final:
		for v in [0.1,0.3,0.7]:hud.box(hp.position.x+hp.size.x*v,hp.position.y+2,3,24,Color("40182cc7"))
	hud.label("%d / %d"%[hud.game.boss,hud.game.full],hp.get_center()+Vector2(0,6),18,Paint.FOAM,1,3)
	if final:hud.label("×10",Vector2(830,66),14,Paint.PAPER,2,2)
	# The strategic map occupies the upper-right corner by itself. Match time,
	# pause, guide, and sound controls are intentionally omitted from the battle
	# HUD according to the new wireframe.
	var map_frame=Rect2(1074,14,192,154)
	hud._block(map_frame)
	hud.panel(map_frame,Color("10263bf9"),Color("866843"))
	hud._minimap()
	hud.label(Zh.STRATEGY_MAP,Vector2(1168,28),13,Paint.GOLD,1,2)

static func corner(hud):
	if not hud.app.show_info or hud.app.selection.size()>0 or hud.app.selected!=null or hud.app.zoom_goal<0.2:return
	var r=Rect2(14,139,263,58)
	hud._block(r)
	hud.cutbox(r,Color("0c243be9"),5)
	hud.box(14,143,3,48,Paint.GOLD)
	var goal=Zh.SELECT_GROUP
	var tip=Zh.DRAG_HINT
	if hud.game.phase==3:
		goal=Zh.GET_LAST_HIT
		tip=Zh.FINAL_HINT
	elif hud.game.meadow:
		if hud.game.posts.any(func(s):return s.team==hud.game.viewer):
			goal=Zh.SECURE_FRONT
			tip=Zh.POST_HINT
		elif hud.app.last_order=="capture":
			goal=Zh.CONTROL_POST
			tip=Zh.GARRISON_HINT
		else:
			goal=Zh.CAPTURE_MINE
			tip=Zh.MAP_FLAG_HINT
	hud.label(goal,Vector2(30,166),16,Paint.GOLD)
	hud.label(tip,Vector2(30,188),12,Paint.FOAM)
	hud._add(Rect2(234,143,34,28),"guidance")
	hud.label("×",Vector2(251,163),18,Paint.MUTED,1)

static func hints(hud):
	var actions=[]
	for t in hud.game.teams:
		if t.cast!=null:actions.append([t.cast.end-hud.game.elapsed,t.id,t.cast.kind,t.cast.power])
	for s in hud.game.shots:
		if s.kind in ["thunder","meteor"]:actions.append([s.eta-hud.game.elapsed,s.team,s.kind,s.pow])
	actions.sort_custom(func(a,b):return a[0]<b[0])
	var row=0
	if hud.app.connected:
		var online=0
		for id in 4:
			if hud.game.is_player(id):online+=1
		var status=Zh.SYNCING if hud.app.lag_warning>0.65 else Zh.ONLINE+Paint.R.LORDS[hud.game.viewer]+Zh.ONLINE_COUNT%online
		hud.cutbox(Rect2(1059,516,205,32),Color("10283dea"))
		hud.label(status,Vector2(1162,537),15,Paint.R.TINT[hud.game.viewer],1)
	if not actions.is_empty() and hud.app.lens>0.13:
		for e in actions:
			var p=Vector2(478,96+row*25)
			hud.cutbox(Rect2(p,Vector2(324,23)),Color("0d2037e1"),3)
			hud.gem(p+Vector2(13,11),5,Paint.R.TINT[e[1]])
			hud.label(Paint.R.LORDS[e[1]]+" · "+Paint.R.NAME[e[2]],p+Vector2(26,17),15,Paint.R.TINT[e[1]])
			hud.label(Zh.DAMAGE%e[3],p+Vector2(219,17),15,Paint.PAPER,2)
			hud.label(Zh.ETA%maxf(0.0,e[0]),p+Vector2(309,17),15,Paint.FOAM,2)
			row+=1
			if row>=5:break
	if hud.app.placement=="" and not hud.app.flag_mode and hud.app.show_info and hud.app.groups.is_empty() and hud.app.selected==null and hud.app.hints_age<45 and hud.game.phase!=3 and hud.app.lens>0.22:
		var p=Vector2(20,522)
		hud.cutbox(Rect2(p.x-4,p.y-17,269,28),Color("0a1d35cb"))
		hud.label(Zh.CAMERA_KEYS,p+Vector2(7,2),14,Paint.PAPER,0,1)

static func messages(hud):
	if hud.game.meadow and hud.app.lens<0.096:return
	var y=186 if hud.app.show_info else 107
	if hud.app.selected!=null:return
	for n in hud.game.notices.slice(0,3):
		var col=Paint.R.TINT[n.team] if n.team>=0 else Paint.PAPER
		var a=clampf(4.0-n.age,0,1)
		var w=Paint.TXT.get_string_size(n.text,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
		hud.cutbox(Rect2(17,y-10,w+23,27),Color(0.04,0.13,0.20,a*0.83),3)
		hud.label(n.text,Vector2(28,y+9),15,Color(col,a))
		y+=30

static func focus_info(hud):
	var b=hud.app.selected
	if b!=null and b.kind=="camp" and b.team==hud.game.viewer and hud.app.context_ui and not (hud.app.selected.has_hp):
		var info=Zh.RALLY_HINT%hud.home.train_queue.size()
		for tr in hud.home.trains:
			if tr.building_id==b.id:info=Zh.TRAINING+Paint.R.race_unit_name(hud.home.race,tr.role)+Zh.DURATION%tr.remain
		hud.cutbox(Rect2(206,514,305,34),Color("112b40ed"))
		hud.label(info,Vector2(219,537),16,Paint.PAPER)
