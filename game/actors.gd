@tool
extends "res://game/paint.gd"

@export_enum("潮渊巨兽","王国与单位","效果") var layer:=0
var view:Rect2
var game
var observed
var zoom:float
var flags:Dictionary={}
var boss_age:=0.0
var night_blend:=0.0

func _process(_dt):
	if not Engine.is_editor_hint():refresh()

func refresh():
	if app==null:return
	time=app.sea_time
	game=app.world
	zoom=app.lens
	view=app.viewbox(280)
	observed=app.selected
	boss_age=app.after
	night_blend=app.night_mix
	queue_redraw()

func _depth(a,b)->bool:
	return a[0]<b[0]

func _draw():
	if game==null:return
	if layer==0:
		if view.has_point(Vector2.ZERO):_kraken()
		if game.storm_time>0:_storm()
		return
	if layer==2:
		_projectiles()
		_fx()
		return
	if app.screen=="title" and game.meadow and not Engine.is_editor_hint():
		_title_guards()
	for t in game.teams:
		for mist in t.mist_fields:
			if view.has_point(mist.p):
				var pulse=0.88+0.08*sin(time*4.0+mist.p.x)
				draw_circle(mist.p,205.0*pulse,Color("7b5ba52b"))
				rim(mist.p,Vector2(205.0*pulse,92.0*pulse),Color("c7a5ec70"),3.0)
		for corpse in t.corpses:
			if view.has_point(corpse.p) and (t.id==game.viewer or game.vision(corpse.p)):
				if not _death_sprite(corpse):
					oval(corpse.p,Vector2(16,6),Color("15192c88"))
					gem(corpse.p-Vector2(0,5),3.5,Color("b6a5c766"))
	var list=[]
	var detail=zoom>0.19
	if app.placement!="":_grid(game.teams[game.viewer])
	for s in game.posts:
		if not view.has_point(s.p):continue
		list.append([s.p.y+40,5,s,null])
		if app.screen!="title":_plot(s)
	for t in game.teams:
		if view.intersects(Rect2(t.base-Vector2(665,414),Vector2(1330,828))):
			for dec in t.objects:
				if view.has_point(dec.p):list.append([dec.p.y,0,dec,t])
			if detail:_sheep(t)
		for b in t.buildings:
			if view.has_point(b.p) and (t.id==game.viewer or game.vision(b.p)):
				list.append([b.p.y+R.area(b.kind).y*30-5,1,b,t])
		for u in t.people:
			if u.away or u.safe or not view.has_point(u.p):continue
			if t.id!=game.viewer and not game.vision(u.p):continue
			if detail or u.kind!="worker":list.append([u.p.y,2,u,t])
		for w in t.wanderers:
			if detail and view.has_point(w.p) and game.vision(w.p):list.append([w.p.y,3,w,t])
		for m in t.threats:
			if view.has_point(m.p) and game.vision(m.p):list.append([m.p.y,4,m,t])
		if t.flagged and game.vision(t.flag):_flag(t.flag,t.id,1.0)
	for m in game.monsters:
		if m.get("guardian",false) and view.has_point(m.p) and game.vision(m.p):
			list.append([m.p.y,4,m,null])
	list.sort_custom(_depth)
	for item in list:
		var obj=item[2]
		var t=item[3]
		var focus=item[1]!=0 and observed!=null and obj.id==observed.id
		if item[1]==2 and app.selection.has(obj.id):
			var r=44 if obj.kind=="lord" else 27
			oval(obj.p,Vector2(r,0.42*r),Color("387a664d"))
			rim(obj.p,Vector2(r,0.42*r),INK,6)
			rim(obj.p,Vector2(r,0.42*r),Color("98ffb5"),3.4)
			if obj.path.size()>0 and zoom>0.34 and app.selection[0]==obj.id:
				var prev=obj.p
				for point in obj.path:
					draw_dashed_line(prev,point,Color("f9ecaf94"),2.6,11.0)
					prev=point
				rim(prev,Vector2(23,12),GOLD,3)
		elif focus:rim(obj.p,Vector2(44,18),GOLD,4)
		match item[1]:
			0:_tree(obj)
			1:
				_building(t,obj)
				if focus and obj.get("rally")!=null:
					draw_dashed_line(obj.p,obj.rally,Color("ffeeada8"),3.0,16.0)
					_flag(obj.rally,t.id,1.0)
			2:
				if detail:_person(t,obj)
				else:gem(obj.p,5.0/zoom,R.TINT[t.id])
			3:_wanderer(t,obj)
			4:_monster(obj)
			5:_landmark(obj)
	for t in game.teams:
		if t.cast!=null:_charging(t)
		if app.screen!="title" and (t.id==game.viewer or game.vision(t.base)) and view.has_point(t.base):
			if zoom<0.51:_pennant(t,t.base+Vector2(0,-261 if t.id<2 else -130),zoom)
			elif t.id!=game.viewer or app.show_names:_pennant(t,game.first(t,"hall").p-Vector2(0,160),zoom)
	if app.placement!="":_ghost(game.teams[game.viewer])
	if app.screen!="title" and app.flag_mode:
		var v=app.mouse_world()
		_flag(v,game.viewer,0.78)
		rim(v,Vector2(118,62),Color("fff2b6ca"),4)

# Place the four heraldic companies on the title screen without creating match units.
func _title_guards():
	for t in game.teams:
		var side=R.SIDES[t.id]
		var p=Vector2(-516*side,257 if t.id<2 else -222)/zoom
		_model("guard",t.id,p+Vector2(-112*side,-56),Color.WHITE)
		_flag(p+Vector2(-52*side,18),t.id,1.25)
		var rider=t.lord.duplicate()
		rider.p=p+Vector2(13*side,-21)
		rider.riding=0 if side==1 else 5
		_rider(rider)
		for j in 3:
			if 7+j>=t.people.size():continue
			var soldier=t.people[7+j].duplicate()
			soldier.face=side
			soldier.p=p+Vector2((85+abs(j-1)*23)*side,(j-1)*51)
			_person(t,soldier)

func _plot(s:Dictionary):
	var p=s.p
	var live=game.vision(s.p)
	var clr=R.TINT[s.team] if live and s.team>=0 else (GOLD if live else Color("aeb7a5"))
	if live and s.contested:clr=DANGER
	if live and s.contender>=0:clr=R.TINT[s.contender]
	oval(p,Vector2(154,101),Color("88573728"))
	rim(p,Vector2.ONE*202,Color(clr,0.72),4.5)
	for i in 20:
		var a=Vector2.from_angle(float(i)*TAU/20.0)
		gem(p+a*202,5,clr)
	if live and s.progress>0:rim(p,Vector2.ONE*195,clr,9,s.progress,-PI/2)

func _landmark(s:Dictionary):
	var p=s.p
	if not game.vision(s.p):
		# Fog keeps the POI as a readable, style-matched silhouette. Ownership,
		# reward and guardian count remain hidden until the site is observed.
		oval(p,Vector2(106,62),Color("52645d80"))
		rim(p,Vector2.ONE*94,Color("b8c5ae8c"),3)
		gem(p-Vector2(0,12),11,Color("d5dfc48c"))
		return
	var col=R.TINT[s.team] if s.team>=0 else GOLD
	var id=s.team if s.team>=0 else 4
	if s.get("guards_left",0)>0:
		# Neutral guardians use the existing Tiny Swords warrior sprite with a
		# restrained amber tint, keeping the scale and palette consistent with
		# player units without creating a second asset family.
		var shown=mini(5,int(s.guards_left))
		for i in shown:
			var a=TAU*float(i)/maxi(1,shown)+time*0.18
			var gp=p+Vector2.from_angle(a)*72.0+Vector2(0,18)
			anim("0/warrior_idle",gp,Vector2(192,192),int(time*8+i),0.34,Vector2(0.5,0.70),false,Color("ffd58ac8"))
	if s.kind=="gold":
		for i in range(-2,3):
			picture("world/gold_stone_5",p+Vector2(i*42,-21+cos(i*1.9)*18),0.96)
		_model("mine",id,p+Vector2(0,15),Color.WHITE)
		icon("gold",p+Vector2(-58,12),46)
	elif s.kind=="relic":
		_model("school",id,p,Color.WHITE)
		anim("magic/rune_ring",p+Vector2(0,28),Vector2(64,64),int(time*9),2.4)
		_beacon(p-Vector2(0,116),maxi(0,s.team))
	elif s.kind=="fort":
		_model("hall",id,p,Color.WHITE)
	elif s.kind=="merc":
		_model("camp",id,p,Color.WHITE)
		icon("sword",p-Vector2(0,22),38)
	else:
		_model("beacon",id,p,Color.WHITE)
		_post(p+Vector2(-52,16))
		_post(p+Vector2(52,16))
	if s.team>=0:_flag(p+Vector2(79,8),s.team,1.04)
	if app.screen=="title" or zoom<0.24 or not game.vision(s.p):return
	var z=clampf(0.95/zoom,0.8,3.4)
	draw_set_transform(p-Vector2(0,178),0,Vector2.ONE*z)
	cutbox(Rect2(-75,-22,150,29),Color("122637e6"))
	gem(Vector2(-60,-8),6,col)
	label(R.NAME.get(str(s.get("kind","")),"据点"),Vector2(6,-2),16,col,1,2)
	if s.get("guards_left",0)>0:label("守护者 %d · 等级 %d"%[s.guards_left,s.get("guard_level",1)],Vector2(0,25),14,DANGER,1,4)
	elif s.get("cleanup",0.0)>0:label("清理中 %.1f"%s.cleanup,Vector2(0,25),14,GOLD,1,4)
	elif s.contested:label("争夺中",Vector2(0,25),16,DANGER,1,4)
	elif s.progress>0:
		gauge(Rect2(-69,9,138,10),s.progress,R.TINT[s.contender])
		cutbox(Rect2(-53,19,106,22),Color("122637e2"))
		label("%d 兵   %d%%"%[s.units,int(100*s.progress)],Vector2(0,35),14,PAPER,1,2)
	draw_set_transform(Vector2.ZERO)


func _pennant(t:Dictionary,p:Vector2,z:float):
	var s=clampf(0.96/z,0.7,12.0)
	var label_txt=R.LORDS[t.id]
	if game.count(game.teams[game.viewer],"beacon")>0 or t.id==game.viewer:label_txt+="  "+str(t.army)+" 兵"
	draw_set_transform(p,0,Vector2.ONE*s)
	var w=104.0 if label_txt.length()>3 else 72.0
	cutbox(Rect2(-w/2,-16,w,28),Color("102239ed"))
	box(-w/2+5,9,w-10,2,R.TINT[t.id])
	label(label_txt,Vector2(0,4),16,R.TINT[t.id],1,1)
	draw_set_transform(Vector2.ZERO)

func _tree(o:Dictionary):
	var p:Vector2=o.p
	var j:int=int(p.x*0.01+p.y*0.04)
	match o.kind:
		"tree":
			var size=Vector2(192,256 if o.style<=2 else 192)
			var shift=Vector2(sin(j)*10,cos(j*3)*8)
			anim("world/tree"+str(o.style),p+shift,size,int(time*7)+j,0.79 if o.style<=2 else 0.87,Vector2(0.5,0.88))
		"grove":
			if o.style==1:picture("world/rock3",p,0.8)
			else:anim("world/bushe"+str(o.style),p,Vector2(128,128),int(time*7)+j,0.84,Vector2(0.5,0.57))
		"ore":
			picture("world/gold_stone_5" if o.style!=3 else "world/gold_stone_3",p-Vector2(0,13),0.95)
			if sin(time*3+j*11)>0.86:_star(p+Vector2(10,-36),GOLD,4.0)

func _flag(p:Vector2,team:int,s:float):
	draw_set_transform(p,0,Vector2.ONE*s)
	box(-4,-80,8,86,Color("573329"))
	box(-2,-78,3,80,Color("e9b576"))
	var col=R.FLAG[team]
	for j in 12:
		var y=roundf(sin(time*3-j*0.55)*2.5)
		var h=31.0-maxf(0,j-8)*5.0
		box(3+j*3,y-78,3,h+4,INK)
		box(3+j*3,y-76,3,h,col)
		box(3+j*3,y-75,3,3,col.lightened(0.4))
		if j>0 and j<8:box(3+j*3,y-60,3,3,Color("ffdf91"))
	box(14,-68,3,19,Color("fff4c4"))
	gem(Vector2(0,-84),8,INK)
	gem(Vector2(0,-84),5,GOLD)
	draw_set_transform(Vector2.ZERO)

func _sheep(t:Dictionary):
	for i in 3:
		var p:Vector2=t.base+Vector2(-202+i*75+sin(time*0.27+i)*16,274+cos(time*0.32+i*41)*19)*Vector2(R.SIDES[t.id],-R.VERTICAL[t.id])
		if not game.walkable(t,game.cell(t.id,p)):continue
		anim("world/sheep_grass",p,Vector2(128,128),int(time*7)+i*3,0.96,Vector2(0.5,0.65),i%2==1)

func _building(t:Dictionary,b:Dictionary):
	var p:Vector2=b.p
	var id:int=b.team
	var k:String=b.kind
	var reverse=R.VERTICAL[id]>0
	var h=124.0
	if b.build<1:
		var size=Vector2(R.area(k)*64)
		_wooden(Rect2(p-size/2+Vector2(4,4),size-Vector2(8,8)))
		for d in [-1,1]:
			box(p.x+d*(size.x/2-9),p.y-size.y*0.36-26,7,48,Color("79412d"))
		if R.MODEL.has(k) or k in R.ALL_LANDMARK_KEYS:_model(k,id,p,Color(0.9,0.87,0.73,0.12+b.build*0.45))
		icon("build",p-Vector2(0,31+sin(time*5)*4),44)
		gauge(Rect2(p-Vector2(43,75),Vector2(86,10)),b.build,GOLD)
		return
	if k=="farm":
		_field(p,b.field)
		h=86
	elif k=="wall":
		var col=Color("605451")
		if b.get("gate",false):
			_gate_piece(t,b,p,id)
		else:
			_wall_piece(t,b,p,col)
		h=60
	else:
		var alpha=1.0
		var h_pos:Vector2=t.lord.p
		if id==game.viewer and h_pos.y<p.y+18 and h_pos.y>p.y-112 and absf(h_pos.x-p.x)<56:alpha=0.61
		_model(k,id,p,Color(1,1,1,alpha))
		if b.build<1.0 and t.race==1 and k in ["wood","farm","school"]:
			var stage=int(b.get("tree_stage",1))
			gauge(Rect2(p.x-31,p.y-108,62,7),b.build,Color("89d58b"))
			label(["幼苗","成长","成熟"][clampi(stage-1,0,2)],p-Vector2(0,114),12,Color("a9edaa"),1,4)
		elif b.build<1.0 and t.race==3 and k in ["wood","farm","school","camp","market"]:
			gauge(Rect2(p.x-31,p.y-108,62,7),b.build,Color("b487d7"))
			label("地下召唤",p-Vector2(0,114),12,Color("d3adf1"),1,4)
		if k=="hall":
			_flag(p+Vector2(38,-102),id,0.68)
			if t.level>1:crown(p-Vector2(0,122),1.0)
			if t.race in [0,2]:
				# Automatic labor is represented at the source. The ring completes
				# one turn every eight seconds, then a worker appears beside the hall.
				var ring=clampf(float(t.get("worker_ring",0.0)),0.0,1.0)
				var ang=float(t.get("worker_ring_angle",0.0))
				rim(p-Vector2(0,142),Vector2(38,14),Color("72e0c4"),3.0,ring,ang-PI/2)
				gem(p-Vector2(0,142)+Vector2.from_angle(ang)*Vector2(38,14),5,Color("ffe08b"))
				if t.get("worker_ring_flash",0.0)>0.0:gem(p-Vector2(0,142),11,Color("fff0a8"))
			h=174
		if k in ["guard","bolt","beacon"]:
			var crest=p-Vector2(0,97)
			if k=="bolt":
				_beacon(crest-Vector2(0,14),id)
				h=175
			elif k=="beacon":
				_flag(p+Vector2(7,-94),id,0.68)
				h=165
			else:
				anim(str(id)+"/archer_idle",crest+Vector2(0,18),Vector2(192,192),int(time*7),0.44,Vector2(0.5,0.70),R.SIDES[id]<0)
				h=137
		if k=="camp":
			for tr in t.trains:
				if tr.get("u",{}).get("site",null)!=null and tr.u.site.get("id",-1)==b.id:gauge(Rect2(p.x-39,p.y-116,78,10),1.0-tr.remain/4.0,CYAN)
		if k in ["mine","wood","market"]:
			var tag={"mine":"ore","wood":"wood","market":"gold"}[k]
			icon(tag,p+Vector2(-30,17),36)
		if k=="school":h=164
		if k=="house":h=101
		if k=="outpost":_flag(p+Vector2(19,-70),id,0.55)
		if night_blend>0.1 and k in ["house","hall","market","camp","school"]:
			var q=p+Vector2(17,8)
			for n in range(3):draw_circle(q,12+n*6,Color(1,0.72,0.24,0.095*night_blend))
			box(q.x-2,q.y-5,6,8,Color("ffe285"))
	if b.hp<b.max and k!="wall" and b.hp<b.max*0.4:
		anim("world/fire_01",p+Vector2(10,-48),Vector2(64,64),int(time*12),1.0)
	if b.hp<b.max or (observed!=null and b.id==observed.id):
		gauge(Rect2(p.x-36,p.y-h,72,8),float(b.hp)/b.max,R.TINT[id])

func _wall_at(t:Dictionary,b:Dictionary,delta:Vector2i):
	var n=t.occupied.get(b.tile+delta)
	if n!=null and n.kind=="wall":return n
	return null

func _wall_piece(t:Dictionary,b:Dictionary,p:Vector2,col:Color):
	var left=_wall_at(t,b,Vector2i.LEFT)!=null
	var right=_wall_at(t,b,Vector2i.RIGHT)!=null
	var up=_wall_at(t,b,Vector2i.UP)!=null
	var down=_wall_at(t,b,Vector2i.DOWN)!=null
	var progress=clampf(float(b.build),0.0,1.0)
	var alpha=0.38+progress*0.62
	var left_edge=-32.0 if left else -28.0
	var right_edge=32.0 if right else 28.0
	var top_edge=-32.0 if up else -27.0
	var bottom_edge=32.0 if down else 27.0
	var body=Rect2(p.x+left_edge,p.y+top_edge,right_edge-left_edge,bottom_edge-top_edge)
	draw_rect(body.grow(3),Color(INK,alpha))
	draw_rect(body,Color("879695",alpha))
	# Shared stone courses remove the seam between vertically adjacent cells.
	for row in 3:
		var y=top_edge+row*18.0
		var hgt=minf(17.0,bottom_edge-y)
		if hgt>0:
			draw_rect(Rect2(p.x+left_edge+2,p.y+y,right_edge-left_edge-4,hgt),Color("9aa2a2" if row%2==0 else "7e8b8b",alpha))
			if row>0:draw_line(Vector2(p.x+left_edge+2,p.y+y),Vector2(p.x+right_edge-2,p.y+y),Color("4f6264",alpha*0.78),2)
	# End caps only appear at the end of a run. This keeps vertical runs joined.
	if not up:
		box(p.x-24,p.y-38,16,12,Color(col,alpha)); box(p.x-22,p.y-36,12,7,Color("c7cec1",alpha))
		box(p.x+8,p.y-38,16,12,Color(col,alpha)); box(p.x+10,p.y-36,12,7,Color("c7cec1",alpha))
	if not down:
		box(p.x-24,p.y+26,16,12,Color(col,alpha)); box(p.x-22,p.y+28,12,7,Color("c7cec1",alpha))
		box(p.x+8,p.y+26,16,12,Color(col,alpha)); box(p.x+10,p.y+28,12,7,Color("c7cec1",alpha))
	if not left:box(p.x-34,p.y-9,8,18,Color(col,alpha))
	if not right:box(p.x+26,p.y-9,8,18,Color(col,alpha))
	if progress<1.0:
		# Timber braces and a muted ghost fill clearly communicate construction.
		box(p.x-25,p.y-2,50,5,Color("a55938",0.80))
		draw_line(Vector2(p.x-22,p.y-24),Vector2(p.x+22,p.y+22),Color("d3945c",0.76),3)
		draw_line(Vector2(p.x+22,p.y-24),Vector2(p.x-22,p.y+22),Color("d3945c",0.76),3)

func _gate_piece(t:Dictionary,b:Dictionary,p:Vector2,id:int):
	var left=_wall_at(t,b,Vector2i.LEFT)!=null
	var right=_wall_at(t,b,Vector2i.RIGHT)!=null
	var up=_wall_at(t,b,Vector2i.UP)!=null
	var down=_wall_at(t,b,Vector2i.DOWN)!=null
	var progress=clampf(float(b.build),0.0,1.0)
	var alpha=0.45+progress*0.55
	# Gate uses the same cool-gray masonry and crenellations as the wall.
	var top=-32.0 if up else -28.0
	var bottom=32.0 if down else 28.0
	var left_edge=-32.0 if left else -30.0
	var right_edge=32.0 if right else 30.0
	draw_rect(Rect2(p.x+left_edge,p.y+top,right_edge-left_edge,bottom-top).grow(3),Color(INK,alpha))
	box(p.x-27,p.y+top+2,15,bottom-top-4,Color("879695",alpha))
	box(p.x+12,p.y+top+2,15,bottom-top-4,Color("879695",alpha))
	for y in range(int(top)+8,int(bottom)-4,16):
		box(p.x-26,p.y+y,13,3,Color("c7cec1",alpha))
		box(p.x+13,p.y+y,13,3,Color("c7cec1",alpha))
	box(p.x-13,p.y+top+3,26,7,Color("9aa2a2",alpha))
	# Match wall end-cap rules so a gate can be inserted into any point of a
	# dragged run without breaking the vertical or horizontal connection.
	if not left:box(p.x-34,p.y-9,8,18,Color("605451",alpha))
	if not right:box(p.x+26,p.y-9,8,18,Color("605451",alpha))
	if not up:
		box(p.x-24,p.y-38,16,12,Color("605451",alpha));box(p.x-22,p.y-36,12,7,Color("c7cec1",alpha))
	if not down:
		box(p.x-24,p.y+26,16,12,Color("605451",alpha));box(p.x-22,p.y+28,12,7,Color("c7cec1",alpha))
	if b.get("open",false):
		box(p.x-22,p.y-18,7,36,Color("a55938",alpha))
		box(p.x+15,p.y-18,7,36,Color("a55938",alpha))
		box(p.x-22,p.y-18,7,4,Color("d18a51",alpha))
		box(p.x+15,p.y-18,7,4,Color("d18a51",alpha))
	else:
		box(p.x-12,p.y-17,24,35,Color("6b4637",alpha))
		for y in [-11,1,13]:box(p.x-10,p.y+y,20,4,Color("b16c40",alpha))
		box(p.x-2,p.y-15,4,31,Color("553735",alpha))
	_flag(p+Vector2(0,-38),id,0.45)

func _model(k:String,id:int,p:Vector2,tint:Color):
	# Landmark art is optional. Any missing landmark illustration falls back to
	# the human house asset so the building remains visible and interactive.
	var model:String=str(R.MODEL.get(k,"house1"))
	var s:float=0.64 if k in ["hall","camp","market","school"] else (0.71 if k in ["house","mine","wood"] else 0.63)
	var foot=Vector2(0,61 if k in ["hall","camp","school"] else 32)
	if k=="market":foot.y=33
	picture(str(id)+"/"+model,p+foot,s,tint,Vector2(0.50,0.93))

func _beacon(p:Vector2,id:int):
	var v=Vector2(0,roundf(sin(time*3.3)*4))
	for n in 3:
		draw_circle(p+v,17+n*5,Color(0.2,0.9,1.0,0.085))
	gem(p+v,19,INK)
	gem(p+v,16,R.FLAG[id])
	gem(p+v,11,CYAN)
	gem(p+v-Vector2(1,3),7,Color.WHITE)
	rim(p+v,Vector2(28,9),CYAN,3,0.72,time*2)

func _post(p:Vector2):
	oval(p,Vector2(9,5),INK)
	box(p.x-8,p.y-19,16,19,Color("5e3729"))
	box(p.x-6,p.y-18,6,18,Color("a3623d"))
	oval(p-Vector2(0,19),Vector2(9,5),INK)
	oval(p-Vector2(0,19),Vector2(7,4),Color("edb879"))

func _wooden(r:Rect2):
	draw_rect(r.grow(3),Color("492938"))
	for i in ceili(r.size.y/14.0):
		var x=r.position.x
		var y=r.position.y+14*i
		var n=minf(r.end.y-y,13.0)
		box(x,y,r.size.x,n,Color("ad6743") if i%2==0 else Color("c48150"))
		box(x,y,r.size.x,2,Color("e49a64"))
		box(x+4,y+5,4,4,Color("724137"))
		box(r.end.x-8,y+5,4,4,Color("724137"))
		box(x+19+(i%2)*11,y+8,18,2,Color("a55938"))

func _field(p:Vector2,f:float):
	var tl=p-Vector2(59,54)
	draw_rect(Rect2(tl-Vector2(3,2),Vector2(123,113)),Color("735037"))
	draw_rect(Rect2(tl,Vector2(117,107)),Color("b16c40"))
	for j in 4:
		box(tl.x+3,tl.y+3+j*26,111,20,Color("864e35"))
		box(tl.x+3,tl.y+3+j*26,111,3,Color("e5a55e"))
		for i in 5:
			var stage=clampi(1+int(f*4)+((i+j)%2),1,4)
			picture("world/rice"+str(stage),tl+Vector2(12+i*23,8+j*26),1.75)
	for e in [Vector2.ZERO,Vector2(116,0),Vector2(0,108),Vector2(116,108)]:_post(tl+e)


func _grid(t:Dictionary):
	if zoom<0.20:return
	var top=game.cell(t.id,view.position)
	var end=game.cell(t.id,view.end)
	for x in range(top.x,end.x+1):
		for y in range(top.y,end.y+1):
			var tile=Vector2i(x,y)
			if not game.ground(t.id,tile):continue
			var p=game.spot(t.id,tile)
			if game.meadow and not game.vision(p):continue
			var ok=game.walkable(t,tile)
			var rect=Rect2(p-Vector2(31,31),Vector2(62,62))
			draw_rect(rect,Color("0e435626") if ok else Color("5b281242"))
			if ok:draw_rect(rect,Color("e7f8d96b"),false,1.5)
	if game.meadow:
		rim(t.base,Vector2.ONE*(690+76*t.level),Color("94d7ffb2"),4)
		for s in game.posts:
			if s.team==t.id:rim(s.p,Vector2.ONE*536,Color("94d7ffb2"),4)

func _ghost(t:Dictionary):
	if app.ui.blocked(app.mouse):return
	var k:String=app.placement
	if k=="wall":
		var tiles=app.wall_preview_tiles()
		if tiles.is_empty():return
		var tint=Color("6effb2") if app.site_issue=="" else DANGER
		for tile in tiles:
			var p=game.spot(t.id,tile)
			var rect=Rect2(p-Vector2(31,31),Vector2(62,62))
			draw_rect(rect,Color(tint,0.28))
			draw_rect(rect,tint,false,3)
			box(p.x-25,p.y-20,50,38,Color("697879b8"))
			box(p.x-25,p.y-20,50,5,Color("c7cec1c8"))
			for x in [p.x-17,p.x+7]:box(x,p.y-32,10,16,Color("879695d8"))
		var first=game.spot(t.id,tiles[0])
		label("墙段 %d 格 · %s"%[tiles.size(),R.cost_text(R.COST.wall)],first-Vector2(0,55),13,tint,1,1)
		return
	var c=app.build_tile()
	var sz=R.area(k)
	var p=game.spot(t.id,c,sz)
	var ok=app.site_issue==""
	var g=Color("6effb2") if ok else DANGER
	var rect=Rect2(p-Vector2(sz*32),Vector2(sz*64))
	draw_rect(rect.grow(1),Color(g,0.42))
	draw_rect(rect.grow(1),g,false,3)
	if R.MODEL.has(k):_model(k,t.id,p,Color(g,0.78))
	elif k=="farm":_field(p,0.55)
	else:_wooden(rect.grow(-6))
	if k=="guard":rim(p,Vector2.ONE*(335+game.count(t,"beacon")*90),Color(1,1,1,0.56),3)
	if k=="bolt":
		_beacon(p-Vector2(0,110),game.viewer)
		draw_dashed_line(p-Vector2(0,120),game.CENTER,Color("b5f7ffb8"),2.4,12.0)
	if k=="beacon":rim(p,Vector2.ONE*295,Color(1,1,1,0.5),3)

func _person(t:Dictionary,u:Dictionary):
	var p:Vector2=u.p
	if u.kind=="lord":
		_rider(u)
		if u.hp<u.max:gauge(Rect2(p.x-28,p.y-93,56,7),float(u.hp)/u.max,R.TINT[u.team])
		return
	var worker=u.kind=="worker"
	var base="worker" if worker else R.PERSON[u.kind]
	var moving=u.anim=="run"
	# Tiny Swords' lancer uses a 320 px cell; the elf guardian strip is on the
	# shared 192 px unit grid, so only the legacy team sheets need the larger
	# source rectangle.
	var long_pike=base=="lancer" and int(t.get("race",-1))!=1
	var s=0.65 if worker else 0.68
	var source="pawn_"+u.anim if worker else base+"_"+u.anim
	if u.anim=="attack":
		# Keep the original Tiny Swords filenames for races that still use the
		# team-colour sheets. The orc resolver below accepts these exact names and
		# aliases the optional generic names when a pack uses them.
		source={"warrior":"warrior_attack1","archer":"archer_shoot","monk":"monk_heal","lancer":"lancer_right_attack"}[base]
	# The elf roster uses its own silhouettes. Idle is intentionally backed by
	# the run strip so every unit has a valid animation without duplicating a
	# nearly identical idle sheet; attack keeps the dedicated action strip.
	if not worker and int(t.get("race",-1))==1:
		var elf_base={"sword":"swordsman","bow":"ranger","spear":"guardian",
			"monk":"priest","mage":"mage","raider":"rogue"}.get(u.kind,base)
		source=elf_base+"_attack" if u.anim=="attack" else elf_base+"_run"
	var scale_s=Vector2(320,320) if long_pike else Vector2(192,192)
	var draw_scale=s
	var offset=Vector2(0.5,0.62 if long_pike else 0.70)
	var sprite_key=_unit_sprite_key(t,u,source)
	var generated_unit:=sprite_key.begins_with("generated_units/")
	var generated_row:=_generated_direction_row(u) if generated_unit else 0
	if generated_unit:
		# The replacement troop art is rendered at half of the resident scale so
		# its larger source silhouette fits the established unit footprint.
		scale_s=Vector2(192,192)
		draw_scale=s*0.5
		offset=Vector2(0.5,0.70)
	# Use the actual imported atlas height for dedicated race art. Orc sheets are
	# authored at 2x HD (384px cells) and rendered at half scale so the world
	# footprint stays identical to the 192px fallback sheets.
	if int(t.get("race",-1))==2 and not generated_unit:
		var sheet=tex(sprite_key)
		if sheet!=null and sheet.get_height()>0:
			var cell_size=float(sheet.get_height())
			scale_s=Vector2(cell_size,cell_size)
			draw_scale=s*192.0/cell_size
			offset=Vector2(0.5,0.70 if cell_size<=192.0 else 0.70)
	var tint=Color.WHITE
	if u.kind=="raider":tint=Color("ffc8bc")
	if u.kind=="mage":tint=Color("cec6ff")
	if t.race!=0:tint=tint.lerp(R.RACE_TINT[t.race],0.14)
	if u.hurt>0:tint=DANGER
	var f=int((u.anim_time if app.screen!="title" else time+u.id)*10)
	oval(p-Vector2(0,3),Vector2(18,6),Color("12295036"))
	anim(sprite_key,p,scale_s,f,draw_scale,offset,(u.face<0) if not generated_unit else false,tint,generated_row)
	if not worker and u.kind in R.TROOPS:gem(p-Vector2(0,67),3.0,R.RACE_TINT[t.race])
	if u.kind=="mage":
		anim("magic/arcane_windup",p+Vector2(17*u.face,-34),Vector2(64,64),int(time*12),0.62)
	if u.kind=="raider":gem(p-Vector2(0,56),4,Color("ffb975"))
	if u.hp<u.max:gauge(Rect2(p.x-20,p.y-74,40,6),float(u.hp)/u.max,R.TINT[u.team])
	if u.kind!="worker" and not t.lord.away and u.p.distance_to(t.lord.p)<190 and not t.threats.is_empty():
		_star(p+Vector2(-12,-65),GOLD,3.0)

func _unit_sprite_key(t:Dictionary,u:Dictionary,source:String)->String:
	# Prefer the converted supplied sheets for every legacy race. They are
	# normalized to six 192 px frames, so the normal animation path can render
	# them without special-case cropping. Missing future art falls back to the
	# human spearman sheet in Match.unit_art_key().
	var race=int(t.get("race",-1))
	if race==3 and str(u.get("kind",""))=="worker":
		# Undead workers use the human farmer placeholder until undead labour art
		# is available. Keep their gameplay role and economy unchanged.
		var human_worker="0/"+source
		if ResourceLoader.exists("res://art/"+human_worker+".png"):return human_worker
	if race in [1,2,3] and str(u.get("kind",""))!="worker":
		var supplied=game.unit_art_key(str(u.get("content_id","")))
		if supplied!="" and ResourceLoader.exists("res://art/"+supplied+".png"):return supplied
	if race==2:
		var preferred="orc/"+source
		if ResourceLoader.exists("res://art/"+preferred+".png"):return preferred
		var aliases={"warrior_run":"warrior_move","archer_run":"archer_move",
			"lancer_run":"lancer_move","monk_run":"monk_move","pawn_run":"pawn_move",
			"warrior_attack1":"warrior_attack","warrior_attack":"warrior_attack1",
			"archer_shoot":"archer_attack","archer_attack":"archer_shoot",
			"lancer_right_attack":"lancer_attack","lancer_attack":"lancer_right_attack",
			"monk_heal":"monk_attack","monk_attack":"monk_heal"}
		var alt=str(aliases.get(source,""))
		if alt!="" and ResourceLoader.exists("res://art/orc/"+alt+".png"):return "orc/"+alt
	return str(t.id)+"/"+source

func _generated_direction_row(u:Dictionary)->int:
	var delta:=Vector2.ZERO
	var path=u.get("path",PackedVector2Array())
	if path is PackedVector2Array and path.size()>0:
		delta=path[0]-u.p
	elif u.get("target",null) is Vector2:
		delta=u.target-u.p
	if delta.length_squared()<4.0:
		delta=Vector2(float(u.get("face",1)),0)
	# Generated rows are front, back, left, right. Positive screen Y is the
	# front-facing row, negative screen Y is the back-facing row.
	if absf(delta.x)>absf(delta.y):return 2 if delta.x<0 else 3
	return 1 if delta.y<0 else 0

func _elf_unit_name(kind:String)->String:
	return {"sword":"swordsman","bow":"ranger","spear":"guardian",
		"monk":"priest","mage":"mage","raider":"rogue"}.get(kind,"swordsman")

func _death_sprite(corpse:Dictionary)->bool:
	var death=corpse.get("death",{})
	if death.is_empty():return false
	var source=str(death.get("source","warrior"))+"_death"
	var team=int(death.get("team",-1))
	if team<0 or team>3:return false
	var age=float(corpse.get("age",0.0))
	var race=int(death.get("race",-1))
	var kind=str(corpse.get("kind",""))
	var key=str(team)+"/"+source
	var frame_count=8
	var duration=0.8
	if race==1 and kind!="worker":
		key="elf/"+_elf_unit_name(kind)+"_death"
		frame_count=4
		duration=0.4
	elif race==2:
		var orc_key="orc/"+source
		if ResourceLoader.exists("res://art/"+orc_key+".png"):
			key=orc_key
			frame_count=6
			duration=0.6
	if not ResourceLoader.exists("res://art/"+key+".png"):return false
	# Hold the fallen frame briefly, then fall back to the ordinary corpse mark.
	if age>=duration:return false
	var frame=mini(frame_count-1,int(age*10.0))
	var cell=Vector2(192,192)
	var offset=Vector2(0.5,0.70)
	var draw_scale=0.68
	var sheet=tex(key)
	if race==2 and sheet!=null and sheet.get_height()>0:
		cell=Vector2(sheet.get_height(),sheet.get_height())
		draw_scale=0.68*192.0/float(sheet.get_height())
	elif source.begins_with("lancer_") and not key.begins_with("elf/") and not key.begins_with("orc/"):
		cell=Vector2(320,320)
		offset=Vector2(0.5,0.62)
	elif sheet!=null and sheet.get_height()>192:
		cell=Vector2(320,320)
		offset=Vector2(0.5,0.62)
	anim(key,corpse.p,cell,frame,draw_scale,offset,int(death.get("face",1))<0,Color.WHITE)
	return true

func _rider(u:Dictionary):
	var p:Vector2=u.p
	var t:int=u.team
	if t==game.viewer and not app.selection.has(u.id):
		oval(p,Vector2(48,16),Color("17407865"))
		rim(p,Vector2(44,15),Color("f8dd88"),4)
		rim(p,Vector2(40,12),R.FLAG[t],3)
	var row:int=u.riding
	var f:int=int(time*6+u.id)%4
	if u.walk:
		row+=3 if row<10 else 2
		f=int(time*11)%8
	var flip=row in [5,8]
	var side=-1 if flip else 1
	var sz=1.26
	var bounce=roundf(sin(f*1.57)*2) if u.walk else 0.0
	var rider_base=p+Vector2((-6 if not flip else 6) if row<10 else 0,-45+bounce)
	if row<10:
		var cloak=PackedVector2Array([rider_base+Vector2(0,-17),rider_base+Vector2(-21*side,2),rider_base+Vector2(-32*side,12),rider_base+Vector2(9*side,10)])
		draw_colored_polygon(cloak,R.FLAG[t])
	anim("world/horse",p,Vector2(80,64),f,sz,Vector2(0.5,1),false,Color.WHITE,row)
	# Small plated surcoat drawn on the mount's saddle, with a separate head anchor.
	var helm=Color("bdd8df")
	var shade=Color("7696af")
	var sash=R.FLAG[t]
	var head=rider_base+Vector2(0,-14)
	draw_set_transform(rider_base.round(),0,Vector2(side,1))
	cutbox(Rect2(-12,-10,23,24),INK,4)
	cutbox(Rect2(-10,-9,19,21),sash.darkened(0.20),3)
	box(-8,-6,12,15,sash)
	box(-5,-6,4,13,Color("ffe493"))
	box(-9,6,18,5,Color("633f38"))
	box(-1,6,6,5,GOLD)
	cutbox(Rect2(-16,-8,13,12),INK,3)
	cutbox(Rect2(-14,-7,10,9),helm,2)
	box(-12,-6,6,3,Color.WHITE)
	box(-14,0,10,3,shade)
	cutbox(Rect2(7,-3,12,8),INK,2)
	box(9,-1,8,4,helm)
	cutbox(Rect2(-13,-24,26,20),INK,5)
	cutbox(Rect2(-11,-22,22,17),helm,4)
	box(-10,-19,4,11,shade)
	box(-6,-21,9,3,Color("fbfff0"))
	box(-6,-10,15,4,shade)
	if row<14:
		box(-3,-16,15,7,INK)
		box(3,-15,3,3,GOLD)
		box(9,-15,2,3,GOLD)
		box(6,-16,2,10,shade)
	else:box(-2,-22,5,15,shade)
	draw_set_transform(Vector2.ZERO)
	crown(head-Vector2(0,12),0.86)
	if t==game.viewer and app.screen!="title":
		var n=head-Vector2(0,41+sin(time*4)*4)
		draw_colored_polygon(PackedVector2Array([n-Vector2(9,0),n+Vector2(9,0),n+Vector2(0,10)]),GOLD)
		if app.show_names:label("领主",n-Vector2(0,6),16,GOLD,1,3)

func _wanderer(t:Dictionary,w:Dictionary):
	var p:Vector2=w.p
	anim("0/pawn_idle",p,Vector2(192,192),int(time*8)+w.id,0.64,Vector2(0.5,0.7),w.id%2==0,Color("e4ceb5"))
	if t.id==game.viewer and app.screen!="title":
		var q=p-Vector2(0,59+sin(time*3+w.id)*4)
		draw_circle(q,13,INK)
		icon("gold",q,21)
		if w==t.recruit:rim(q,Vector2(16,16),GOLD,3)

func _monster(m:Dictionary):
	var p:Vector2=m.p
	if m.get("warn",0.0)>0:
		var f=clampf(m.warn/maxf(0.01,m.get("duration",1.0)),0.0,1.0)
		rim(p,Vector2(74,41),DANGER,4.0)
		rim(p,Vector2(74,41)*maxf(0.1,f),Color("ffce7a"),4.0)
		label("!",p-Vector2(0,26),32,Color("fff574"),1,4)
		return
	var frame=int(m.age*9)
	var tint=Color("ff9977") if m.flash>0 else Color.WHITE
	var attack=m.strike>0
	if m.get("guardian",false):
		var type=int(m.get("guardian_type",0))
		# Temporary neutral guardian stand-ins use the existing small monster
		# sprites. This keeps the silhouette distinct from player troops while
		# avoiding a second asset family until dedicated guardian art is added.
		var model=["slime_king","watcher_eye","slime_king"][type%3]
		var tint_guard=Color("ffd58a") if m.flash<=0 else DANGER
		oval(p,Vector2(28,10),Color("13123865"))
		anim("sea/"+model+("_attack" if attack else "_idle"),p-Vector2(0,8),Vector2(32,32),frame,1.18,Vector2(0.5,1),false,tint_guard)
		gem(p-Vector2(0,42),3.5,Color("ffd58a"))
	elif m.kind=="tentacle":
		_arm(p,3.0,frame,attack,false,tint)
	else:
		if m.kind=="invasion":
			anim(str(m.team)+"/warrior_"+("attack1" if attack else "run"),p,Vector2(192,192),frame,0.85,Vector2(0.5,0.70),m.p.x>m.home.x,tint)
		else:
			var model="slime_king" if m.kind=="slime" else "watcher_eye"
			var yy=7*sin(time*4+m.id)
			oval(p,Vector2(28,10),Color("13123865"))
			if not game.ground(m.target,game.cell(m.target,p)):rim(p,Vector2(27,11),Color("abf2efae"),3)
			anim("sea/"+model+("_attack" if attack else "_idle"),p-Vector2(0,8+yy),Vector2(32,32),frame,2.1,Vector2(0.5,1),m.p.x>m.home.x,tint)
	gauge(Rect2(p-Vector2(29,88),Vector2(58,8)),float(m.hp)/m.max,DANGER)

func _star(p:Vector2,c:Color,r:float):
	box(p.x-r,p.y-1,2*r,3,c)
	box(p.x-1,p.y-r,3,2*r,c)
	box(p.x-1,p.y-1,3,3,Color.WHITE)

func _arm(p:Vector2,s:float,frame:int,attack:bool,flip:bool,tint:Color):
	var key="sea/kraken_tentacle_"+("attack" if attack else "idle")
	if game.phase>=2:key+="_enraged"
	var y=24.0
	_foam(p,10*s)
	var dst=Rect2(p-Vector2(16,y)*s,Vector2(32*s,y*s))
	if flip:dst.size.x=-dst.size.x
	cut(key,dst,Rect2(posmod(frame,6 if attack else 4)*32,0,32,y),tint)
	_lip(p,9*s)

func _foam(p:Vector2,r:float):
	oval(p,Vector2(r*1.09,r*0.28),Color("094369"))
	rim(p,Vector2(r*1.08,r*0.30),Color("89ede6"),5.0,0.72,time*1.8+p.x)
	rim(p,Vector2(r*1.2,r*0.39),Color("57cde0aa"),4.0,0.5,-time*1.3)

func _lip(p:Vector2,r:float):
	for j in 2:
		for i in 16:
			var x=(i/15.0*2-1)*r
			var y=(sin(i*1.8+time*4+j)*0.04+0.06*j+0.04)*r
			box(p.x+x-4,p.y+y-6,9+0.13*r,9,Color("1e739c") if j==0 else Color("246084"))
	for i in 21:
		var t=(i+floorf(time*5))/21.0
		var a=TAU*t
		var v=p+Vector2(cos(a)*r,sin(a)*r*0.25)
		if sin(a)>0 or absf(cos(a))>0.85:
			box(v.x,v.y,r*0.19,4,Color("e4fcf9") if i%3 else Color("64d8de"))

func _kraken():
	var rage=game.phase>=2
	var hit=game.red_flash>0
	var f=int(time*8)
	var tint=Color("fff2dd") if not hit else Color(1.26,1.12,1.08)
	var p=Vector2(0,29+roundf(sin(time*2.8)*6))
	for j in 5:
		var rr=125+j*33+sin(time*2+j*3)*6
		rim(Vector2.ZERO,Vector2(rr,rr*0.54),Color("6dd5e54c") if not rage else Color("ff86ae62"),5,0.62,1.25*time+j*2.6)
	if boss_age>1.45 and game.winner>=0:return
	var attack=f%53<7
	for j in range(2):
		var dir=1 if j==1 else -1
		var foot=Vector2(dir*124,-34+sin(time*2+j)*5)
		_arm(foot,4.0+(0.5 if rage else 0.0),int(time*5+j*12),attack,dir>0,tint)
	var key="sea/kraken_"+("attack" if attack else "idle")
	if rage:key+="_enraged"
	var cnt=6 if attack else 4
	if game.winner>=0:
		key="sea/kraken_death"
		cnt=6
		f=mini(5,int(boss_age*5))
		p.y+=minf(1.0,boss_age)*58
	_foam(p,96)
	var scale_factor=5.7
	cut(key,Rect2(p-Vector2(24,36)*scale_factor,Vector2(48,36)*scale_factor),Rect2(posmod(f,cnt)*48,0,48,36),tint)
	_lip(p,76)
	for j in range(2):
		var dir=1 if j==1 else -1
		var foot=Vector2(dir*108,68+sin(time*3+1.5*j)*6)
		_arm(foot,4.4,int(time*5+j*17),int(time*2+j)%11==0,dir<0,tint)
	if game.winner<0:
		for i in 21:
			var q=time*(0.75+fmod(i,0.5))+i*7.591
			var rad=118+38*sin(i*6.5+time*1.1)
			var v=Vector2(cos(q)*rad,sin(q)*rad*0.58+24+sin(q)*23)
			if v.y<0 and absf(v.x)<87:continue
			box(v.x,v.y,4+(i%3)*2,4,Color("b3eff5d9"))

func _storm():
	var c:Vector2=game.storm
	oval(c,Vector2(145,102),Color("36376963"))
	for i in 9:
		rim(c,Vector2(37+i*12,21+i*9),Color("af8cf39c"),4,0.50,time*3+i*1.15)
	label("风暴  航速减缓",c-Vector2(0,115),18,Color("e6c8ff"),1,3)


func _charging(t:Dictionary):
	var s=t.cast
	var p:Vector2=s.origin.p-Vector2(0,138)
	var f=1.0-s.time/s.total
	var key="lightning_windup" if s.kind=="thunder" else "fire_windup"
	anim("magic/"+key,p,Vector2(64,64),int(time*10),2.6+f*1.6)
	for j in 9:
		var a=time*4+j*TAU/9
		var v=Vector2.from_angle(a)*(62-f*44)
		gem(p+v,4,R.TINT[t.id])
	var color=Color(R.TINT[t.id],0.66)
	draw_dashed_line(p,game.CENTER,color,2.0,14.0)
	gauge(Rect2(p.x-55,p.y-74,110,12),f,GOLD)
	label(R.NAME[s.kind]+" %.1f"%s.time,p-Vector2(0,81),18,R.TINT[t.id],1,3)

func _projectiles():
	for s in game.shots:
		var p:Vector2=s.p
		if not view.has_point(p):continue
		var team_col=R.TINT[s.team]
		var v:Vector2=(s.end-s.start).normalized()
		if s.kind in ["meteor","thunder","auto","echo"]:
			var big=s.kind in ["meteor","thunder"]
			var tint=Color("ff914a") if s.kind=="meteor" else Color("8de9fc")
			var span=118.0 if big else 52.0
			for j in 7:
				var r=float(j)/7.0
				var trail=p-v*r*span
				var width=(1.0-r)*(17.0 if big else 7.0)
				draw_line(trail,trail-v*span/7.0,Color(team_col,0.7-r*0.58),width)
				if s.kind=="thunder":
					draw_line(trail,trail-v*span/7.0+v.orthogonal()*sin(time*59+j)*8,Color.WHITE,2.5)
				if j%2==0:_star(trail+v.orthogonal()*sin(time+j*47)*9,tint,4.5-r*3)
			var key="fireball" if s.kind=="meteor" else "spark_orb"
			draw_set_transform(p,v.angle())
			anim("magic/"+key,Vector2.ZERO,Vector2(64,64),int(time*12),2.2 if big else 1.0)
			draw_set_transform(Vector2.ZERO)
			if big:
				_star(p,Color.WHITE,9)
				label(R.LORDS[s.team],p-Vector2(0,58),20,team_col,1,4)
		else:
			draw_line(p-v*27,p,team_col,4)
			draw_line(p-v*15,p,Color.WHITE,2)
			gem(p,4,Color.WHITE)

func _fx():
	for e in game.effects:
		var p:Vector2=e.p
		if not view.has_point(p):continue
		var f=clampf(e.age/e.life,0.0,0.9999)
		var col=R.TINT[e.team] if e.team>=0 else FOAM
		match e.kind:
			"ring":
				rim(p,Vector2(66,33)*(f+0.33),Color(col,1.0-f),4)
				for i in 7:
					_star(p+Vector2.from_angle(TAU/7*i)*(10+f*56),GOLD,4.0*(1.0-f))
			"gain":
				if zoom<0.48:continue
				var v=p-Vector2(0,f*43)
				icon(["gold","wood","ore","food"][e.team],v-Vector2(16,0),22)
				label(e.text,v+Vector2(0,6),18,Color(FOAM,1.0-f*0.6),0,3)
			"damage","crit":
				var big=e.kind=="crit"
				label(e.text,p-Vector2(0,80*f),34 if big else 23,col,1,5)
			"burst","splash":
				anim("world/explosion_01" if e.kind=="burst" else "world/water_splash",p,Vector2(192,192),int(f*8),1.4)
			"bolt":
				anim("magic/lightning_strike",p-Vector2(0,40),Vector2(64,64),int(f*10),4.6)
			"dust":
				anim("world/dust_01",p,Vector2(64,64),int(f*8),1.15)
			"coin":
				var v=e.p.lerp(e.end,f)-Vector2(0,65+70*sin(f*PI))
				icon("gold",v,32)
			"limb":
				_arm(p,2.7,int(f*6),true,p.x>0,Color.WHITE)
			"breaker":
				var e_radius=138+4*sin(f*16)
				oval(p,Vector2(e_radius,e_radius*0.95),Color("ff653427"))
				rim(p,Vector2.ONE*e_radius,DANGER,4.5)
				rim(p,Vector2.ONE*e_radius*(1-f),GOLD,3.5)
				label("!",p-Vector2(0,40),38,Color("fff0b0"),1,4)
			"heal":
				anim("world/heal_effect",p-Vector2(0,35),Vector2(192,192),int(f*11),0.8)
			"hit":
				for j in 6:
					var n=Vector2.from_angle(TAU*j/6+f*0.11)
					draw_line(p+n*f*28,p+n*(10+f*37),Color(col,1-f),4)
				_star(p,Color.WHITE,7*(1.0-f))

