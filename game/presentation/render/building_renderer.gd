@tool
extends RefCounted
const Model=preload("res://game/domain/model/types.gd")
const Palette=preload("res://game/presentation/theme/palette.gd")
const FxRenderer=preload("res://game/presentation/render/fx_renderer.gd")
const Visuals=preload("res://game/content/visuals.gd")

static func plot(canvas,s:Model.Objective):
	var p=s.p
	var live=canvas.game.vision(s.p)
	var clr=Palette.R.TINT[s.team] if live and s.team>=0 else (Palette.GOLD if live else Color("aeb7a5"))
	if live and s.contested:clr=Palette.DANGER
	if live and s.contender>=0:clr=Palette.R.TINT[s.contender]
	canvas.oval(p,Vector2(154,101),Color("88573728"))
	canvas.rim(p,Vector2.ONE*202,Color(clr,0.72),4.5)
	for i in 20:
		var a=Vector2.from_angle(float(i)*TAU/20.0)
		canvas.gem(p+a*202,5,clr)
	if live and s.progress>0:canvas.rim(p,Vector2.ONE*195,clr,9,s.progress,-PI/2)

static func landmark(canvas,s:Model.Objective):
	var p=s.p
	if not canvas.game.vision(s.p):
		# Fog keeps the POI as a readable, style-matched silhouette. Ownership,
		# reward and guardian count remain hidden until the site is observed.
		canvas.oval(p,Vector2(106,62),Color("52645d80"))
		canvas.rim(p,Vector2.ONE*94,Color("b8c5ae8c"),3)
		canvas.gem(p-Vector2(0,12),11,Color("d5dfc48c"))
		return
	var col=Palette.R.TINT[s.team] if s.team>=0 else Palette.GOLD
	var id=s.team if s.team>=0 else 4
	if s.guards_left>0:
		# Neutral guardians use the existing Tiny Swords warrior sprite with a
		# restrained amber tint, keeping the scale and palette consistent with
		# player units without creating a second asset family.
		var shown=mini(5,int(s.guards_left))
		for i in shown:
			var a=TAU*float(i)/maxi(1,shown)+canvas.time*0.18
			var gp=p+Vector2.from_angle(a)*72.0+Vector2(0,18)
			canvas.anim("0/warrior_idle",gp,Vector2(192,192),int(canvas.time*8+i),0.34,Vector2(0.5,0.70),false,Color("ffd58ac8"))
	if s.kind=="gold":
		for i in range(-2,3):
			canvas.picture("world/gold_stone_5",p+Vector2(i*42,-21+cos(i*1.9)*18),0.96)
		model(canvas,"mine",id,p+Vector2(0,15),Color.WHITE)
		canvas.icon("gold",p+Vector2(-58,12),46)
	elif s.kind=="relic":
		model(canvas,"school",id,p,Color.WHITE)
		canvas.anim("magic/rune_ring",p+Vector2(0,28),Vector2(64,64),int(canvas.time*9),2.4)
		beacon(canvas,p-Vector2(0,116),maxi(0,s.team))
	elif s.kind=="fort":
		model(canvas,"hall",id,p,Color.WHITE)
	elif s.kind=="merc":
		model(canvas,"camp",id,p,Color.WHITE)
		canvas.icon("sword",p-Vector2(0,22),38)
	else:
		model(canvas,"beacon",id,p,Color.WHITE)
		post(canvas,p+Vector2(-52,16))
		post(canvas,p+Vector2(52,16))
	if s.team>=0:flag(canvas,p+Vector2(79,8),s.team,1.04)
	if canvas.app.screen=="title" or canvas.zoom<0.24 or not canvas.game.vision(s.p):return
	var z=clampf(0.95/canvas.zoom,0.8,3.4)
	canvas.draw_set_transform(p-Vector2(0,178),0,Vector2.ONE*z)
	canvas.cutbox(Rect2(-75,-22,150,29),Color("122637e6"))
	canvas.gem(Vector2(-60,-8),6,col)
	canvas.label(Palette.R.NAME.get(str(s.kind),"据点"),Vector2(6,-2),16,col,1,2)
	if s.guards_left>0:canvas.label("守护者 %d · 等级 %d"%[s.guards_left,s.guard_level],Vector2(0,25),14,Palette.DANGER,1,4)
	elif s.cleanup>0:canvas.label("清理中 %.1f"%s.cleanup,Vector2(0,25),14,Palette.GOLD,1,4)
	elif s.contested:canvas.label("争夺中",Vector2(0,25),16,Palette.DANGER,1,4)
	elif s.progress>0:
		canvas.gauge(Rect2(-69,9,138,10),s.progress,Palette.R.TINT[s.contender])
		canvas.cutbox(Rect2(-53,19,106,22),Color("122637e2"))
		canvas.label("%d 兵   %d%%"%[s.units,int(100*s.progress)],Vector2(0,35),14,Palette.PAPER,1,2)
	canvas.draw_set_transform(Vector2.ZERO)

static func pennant(canvas,t:Model.Team,p:Vector2,z:float):
	var s=clampf(0.96/z,0.7,12.0)
	var label_txt=Palette.R.LORDS[t.id]
	if canvas.game.count(canvas.game.teams[canvas.game.viewer],"beacon")>0 or t.id==canvas.game.viewer:
		label_txt+="  "+str(t.army)+" 兵"
	canvas.draw_set_transform(p,0,Vector2.ONE*s)
	var w=104.0 if label_txt.length()>3 else 72.0
	canvas.cutbox(Rect2(-w/2,-16,w,28),Color("102239ed"))
	canvas.box(-w/2+5,9,w-10,2,Palette.R.TINT[t.id])
	canvas.label(label_txt,Vector2(0,4),16,Palette.R.TINT[t.id],1,1)
	canvas.draw_set_transform(Vector2.ZERO)

static func tree(canvas,o:Model.Site):
	var p:Vector2=o.p
	var j:int=int(p.x*0.01+p.y*0.04)
	match o.kind:
		"tree":
			var size=Vector2(192,256 if o.style<=2 else 192)
			var shift=Vector2(sin(j)*10,cos(j*3)*8)
			canvas.anim("world/tree"+str(o.style),p+shift,size,int(canvas.time*7)+j,0.79 if o.style<=2 else 0.87,Vector2(0.5,0.88))
		"grove":
			if o.style==1:canvas.picture("world/rock3",p,0.8)
			else:canvas.anim("world/bushe"+str(o.style),p,Vector2(128,128),int(canvas.time*7)+j,0.84,Vector2(0.5,0.57))
		"ore":
			canvas.picture("world/gold_stone_5" if o.style!=3 else "world/gold_stone_3",p-Vector2(0,13),0.95)
			if sin(canvas.time*3+j*11)>0.86:FxRenderer.star(canvas,p+Vector2(10,-36),Palette.GOLD,4.0)

static func flag(canvas,p:Vector2,team:int,s:float):
	canvas.draw_set_transform(p,0,Vector2.ONE*s)
	canvas.box(-4,-80,8,86,Color("573329"))
	canvas.box(-2,-78,3,80,Color("e9b576"))
	var col=Palette.R.FLAG[team]
	for j in 12:
		var y=roundf(sin(canvas.time*3-j*0.55)*2.5)
		var h=31.0-maxf(0,j-8)*5.0
		canvas.box(3+j*3,y-78,3,h+4,Palette.INK)
		canvas.box(3+j*3,y-76,3,h,col)
		canvas.box(3+j*3,y-75,3,3,col.lightened(0.4))
		if j>0 and j<8:canvas.box(3+j*3,y-60,3,3,Color("ffdf91"))
	canvas.box(14,-68,3,19,Color("fff4c4"))
	canvas.gem(Vector2(0,-84),8,Palette.INK)
	canvas.gem(Vector2(0,-84),5,Palette.GOLD)
	canvas.draw_set_transform(Vector2.ZERO)

static func sheep(canvas,t:Model.Team):
	for i in 3:
		var p:Vector2=t.base+Vector2(-202+i*75+sin(canvas.time*0.27+i)*16,274+cos(canvas.time*0.32+i*41)*19)*Vector2(Palette.R.SIDES[t.id],-Palette.R.VERTICAL[t.id])
		if not canvas.game.walkable(t,canvas.game.cell(t.id,p)):continue
		canvas.anim("world/sheep_grass",p,Vector2(128,128),int(canvas.time*7)+i*3,0.96,Vector2(0.5,0.65),i%2==1)

static func building(canvas,t:Model.Team,b:Model.Building):
	var p:Vector2=b.p
	var id:int=b.team
	var k:String=b.kind
	var reverse=Palette.R.VERTICAL[id]>0
	var h=124.0
	if b.build<1:
		var size=Vector2(Palette.R.area(k)*64)
		wooden(canvas,Rect2(p-size/2+Vector2(4,4),size-Vector2(8,8)))
		for d in [-1,1]:
			canvas.box(p.x+d*(size.x/2-9),p.y-size.y*0.36-26,7,48,Color("79412d"))
		if Palette.R.MODEL.has(k) or k in Palette.R.ALL_LANDMARK_KEYS:model(canvas,k,id,p,Color(0.9,0.87,0.73,0.12+b.build*0.45))
		canvas.icon("build",p-Vector2(0,31+sin(canvas.time*5)*4),44)
		canvas.gauge(Rect2(p-Vector2(43,75),Vector2(86,10)),b.build,Palette.GOLD)
		return
	if k=="farm":
		field(canvas,p,b.field)
		h=86
	elif k=="wall":
		var col=Color("605451")
		if b.gate:
			gate_piece(canvas,t,b,p,id)
		else:
			wall_piece(canvas,t,b,p,col)
		h=60
	else:
		var alpha=1.0
		var h_pos:Vector2=t.lord.p
		if id==canvas.game.viewer and h_pos.y<p.y+18 and h_pos.y>p.y-112 and absf(h_pos.x-p.x)<56:alpha=0.61
		model(canvas,k,id,p,Color(1,1,1,alpha))
		if b.build<1.0 and t.race==1 and k in ["wood","farm","school"]:
			var stage=int(b.tree_stage)
			canvas.gauge(Rect2(p.x-31,p.y-108,62,7),b.build,Color("89d58b"))
			canvas.label(["幼苗","成长","成熟"][clampi(stage-1,0,2)],p-Vector2(0,114),12,Color("a9edaa"),1,4)
		elif b.build<1.0 and t.race==3 and k in ["wood","farm","school","camp","market"]:
			canvas.gauge(Rect2(p.x-31,p.y-108,62,7),b.build,Color("b487d7"))
			canvas.label("地下召唤",p-Vector2(0,114),12,Color("d3adf1"),1,4)
		if k=="hall":
			flag(canvas,p+Vector2(38,-102),id,0.68)
			if t.level>1:canvas.crown(p-Vector2(0,122),1.0)
			if t.race in [0,2]:
				# Automatic labor is represented at the source. The ring completes
				# one turn every eight seconds, then a worker appears beside the hall.
				var ring=clampf(float(t.worker_ring),0.0,1.0)
				var ang=float(t.worker_ring_angle)
				canvas.rim(p-Vector2(0,142),Vector2(38,14),Color("72e0c4"),3.0,ring,ang-PI/2)
				canvas.gem(p-Vector2(0,142)+Vector2.from_angle(ang)*Vector2(38,14),5,Color("ffe08b"))
				if t.worker_ring_flash>0.0:canvas.gem(p-Vector2(0,142),11,Color("fff0a8"))
			h=174
		if k in ["guard","bolt","beacon"]:
			var crest=p-Vector2(0,97)
			if k=="bolt":
				beacon(canvas,crest-Vector2(0,14),id)
				h=175
			elif k=="beacon":
				flag(canvas,p+Vector2(7,-94),id,0.68)
				h=165
			else:
				canvas.anim(str(id)+"/archer_idle",crest+Vector2(0,18),Vector2(192,192),int(canvas.time*7),0.44,Vector2(0.5,0.70),Palette.R.SIDES[id]<0)
				h=137
		if k=="camp":
			for tr in t.trains:
				if tr.building_id==b.id:canvas.gauge(Rect2(p.x-39,p.y-116,78,10),1.0-tr.remain/4.0,Palette.CYAN)
		if k in ["mine","wood","market"]:
			var tag={"mine":"ore","wood":"wood","market":"gold"}[k]
			canvas.icon(tag,p+Vector2(-30,17),36)
		if k=="school":h=164
		if k=="house":h=101
		if k=="outpost":flag(canvas,p+Vector2(19,-70),id,0.55)
		if canvas.night_blend>0.1 and k in ["house","hall","market","camp","school"]:
			var q=p+Vector2(17,8)
			for n in range(3):canvas.draw_circle(q,12+n*6,Color(1,0.72,0.24,0.095*canvas.night_blend))
			canvas.box(q.x-2,q.y-5,6,8,Color("ffe285"))
	if b.hp<b.max and k!="wall" and b.hp<b.max*0.4:
		canvas.anim("world/fire_01",p+Vector2(10,-48),Vector2(64,64),int(canvas.time*12),1.0)
	if b.hp<b.max or (canvas.observed!=null and b.id==canvas.observed.id):
		canvas.gauge(Rect2(p.x-36,p.y-h,72,8),float(b.hp)/b.max,Palette.R.TINT[id])

static func wall_at(canvas,t:Model.Team,b:Model.Building,delta:Vector2i):
	var n=t.occupied.get(b.tile+delta)
	if n!=null and n.kind=="wall":return n
	return null

static func wall_piece(canvas,t:Model.Team,b:Model.Building,p:Vector2,col:Color):
	var left=wall_at(canvas,t,b,Vector2i.LEFT)!=null
	var right=wall_at(canvas,t,b,Vector2i.RIGHT)!=null
	var up=wall_at(canvas,t,b,Vector2i.UP)!=null
	var down=wall_at(canvas,t,b,Vector2i.DOWN)!=null
	var progress=clampf(float(b.build),0.0,1.0)
	var alpha=0.38+progress*0.62
	var left_edge=-32.0 if left else -28.0
	var right_edge=32.0 if right else 28.0
	var top_edge=-32.0 if up else -27.0
	var bottom_edge=32.0 if down else 27.0
	var body=Rect2(p.x+left_edge,p.y+top_edge,right_edge-left_edge,bottom_edge-top_edge)
	canvas.draw_rect(body.grow(3),Color(Palette.INK,alpha))
	canvas.draw_rect(body,Color("879695",alpha))
	# Shared stone courses remove the seam between vertically adjacent cells.
	for row in 3:
		var y=top_edge+row*18.0
		var hgt=minf(17.0,bottom_edge-y)
		if hgt>0:
			canvas.draw_rect(Rect2(p.x+left_edge+2,p.y+y,right_edge-left_edge-4,hgt),Color("9aa2a2" if row%2==0 else "7e8b8b",alpha))
			if row>0:canvas.draw_line(Vector2(p.x+left_edge+2,p.y+y),Vector2(p.x+right_edge-2,p.y+y),Color("4f6264",alpha*0.78),2)
	# End caps only appear at the end of a run. This keeps vertical runs joined.
	if not up:
		canvas.box(p.x-24,p.y-38,16,12,Color(col,alpha)); canvas.box(p.x-22,p.y-36,12,7,Color("c7cec1",alpha))
		canvas.box(p.x+8,p.y-38,16,12,Color(col,alpha)); canvas.box(p.x+10,p.y-36,12,7,Color("c7cec1",alpha))
	if not down:
		canvas.box(p.x-24,p.y+26,16,12,Color(col,alpha)); canvas.box(p.x-22,p.y+28,12,7,Color("c7cec1",alpha))
		canvas.box(p.x+8,p.y+26,16,12,Color(col,alpha)); canvas.box(p.x+10,p.y+28,12,7,Color("c7cec1",alpha))
	if not left:canvas.box(p.x-34,p.y-9,8,18,Color(col,alpha))
	if not right:canvas.box(p.x+26,p.y-9,8,18,Color(col,alpha))
	if progress<1.0:
		# Timber braces and a muted ghost fill clearly communicate construction.
		canvas.box(p.x-25,p.y-2,50,5,Color("a55938",0.80))
		canvas.draw_line(Vector2(p.x-22,p.y-24),Vector2(p.x+22,p.y+22),Color("d3945c",0.76),3)
		canvas.draw_line(Vector2(p.x+22,p.y-24),Vector2(p.x-22,p.y+22),Color("d3945c",0.76),3)

static func gate_piece(canvas,t:Model.Team,b:Model.Building,p:Vector2,id:int):
	var left=wall_at(canvas,t,b,Vector2i.LEFT)!=null
	var right=wall_at(canvas,t,b,Vector2i.RIGHT)!=null
	var up=wall_at(canvas,t,b,Vector2i.UP)!=null
	var down=wall_at(canvas,t,b,Vector2i.DOWN)!=null
	var progress=clampf(float(b.build),0.0,1.0)
	var alpha=0.45+progress*0.55
	# Gate uses the same cool-gray masonry and crenellations as the wall.
	var top=-32.0 if up else -28.0
	var bottom=32.0 if down else 28.0
	var left_edge=-32.0 if left else -30.0
	var right_edge=32.0 if right else 30.0
	canvas.draw_rect(Rect2(p.x+left_edge,p.y+top,right_edge-left_edge,bottom-top).grow(3),Color(Palette.INK,alpha))
	canvas.box(p.x-27,p.y+top+2,15,bottom-top-4,Color("879695",alpha))
	canvas.box(p.x+12,p.y+top+2,15,bottom-top-4,Color("879695",alpha))
	for y in range(int(top)+8,int(bottom)-4,16):
		canvas.box(p.x-26,p.y+y,13,3,Color("c7cec1",alpha))
		canvas.box(p.x+13,p.y+y,13,3,Color("c7cec1",alpha))
	canvas.box(p.x-13,p.y+top+3,26,7,Color("9aa2a2",alpha))
	# Match wall end-cap rules so a gate can be inserted into any point of a
	# dragged run without breaking the vertical or horizontal connection.
	if not left:canvas.box(p.x-34,p.y-9,8,18,Color("605451",alpha))
	if not right:canvas.box(p.x+26,p.y-9,8,18,Color("605451",alpha))
	if not up:
		canvas.box(p.x-24,p.y-38,16,12,Color("605451",alpha));canvas.box(p.x-22,p.y-36,12,7,Color("c7cec1",alpha))
	if not down:
		canvas.box(p.x-24,p.y+26,16,12,Color("605451",alpha));canvas.box(p.x-22,p.y+28,12,7,Color("c7cec1",alpha))
	if b.open:
		canvas.box(p.x-22,p.y-18,7,36,Color("a55938",alpha))
		canvas.box(p.x+15,p.y-18,7,36,Color("a55938",alpha))
		canvas.box(p.x-22,p.y-18,7,4,Color("d18a51",alpha))
		canvas.box(p.x+15,p.y-18,7,4,Color("d18a51",alpha))
	else:
		canvas.box(p.x-12,p.y-17,24,35,Color("6b4637",alpha))
		for y in [-11,1,13]:canvas.box(p.x-10,p.y+y,20,4,Color("b16c40",alpha))
		canvas.box(p.x-2,p.y-15,4,31,Color("553735",alpha))
	flag(canvas,p+Vector2(0,-38),id,0.45)

static func model(canvas,k:String,id:int,p:Vector2,tint:Color):
	# Landmark art is optional. Any missing landmark illustration falls back to
	# the human house asset so the building remains visible and interactive.
	var model=Visuals.building_sheet(k,id)
	var s:float=0.64 if k in ["hall","camp","market","school"] else (0.71 if k in ["house","mine","wood"] else 0.63)
	var foot=Vector2(0,61 if k in ["hall","camp","school"] else 32)
	if k=="market":foot.y=33
	canvas.picture(model,p+foot,s,tint,Vector2(0.50,0.93))

static func beacon(canvas,p:Vector2,id:int):
	var v=Vector2(0,roundf(sin(canvas.time*3.3)*4))
	for n in 3:
		canvas.draw_circle(p+v,17+n*5,Color(0.2,0.9,1.0,0.085))
	canvas.gem(p+v,19,Palette.INK)
	canvas.gem(p+v,16,Palette.R.FLAG[id])
	canvas.gem(p+v,11,Palette.CYAN)
	canvas.gem(p+v-Vector2(1,3),7,Color.WHITE)
	canvas.rim(p+v,Vector2(28,9),Palette.CYAN,3,0.72,canvas.time*2)

static func post(canvas,p:Vector2):
	canvas.oval(p,Vector2(9,5),Palette.INK)
	canvas.box(p.x-8,p.y-19,16,19,Color("5e3729"))
	canvas.box(p.x-6,p.y-18,6,18,Color("a3623d"))
	canvas.oval(p-Vector2(0,19),Vector2(9,5),Palette.INK)
	canvas.oval(p-Vector2(0,19),Vector2(7,4),Color("edb879"))

static func wooden(canvas,r:Rect2):
	canvas.draw_rect(r.grow(3),Color("492938"))
	for i in ceili(r.size.y/14.0):
		var x=r.position.x
		var y=r.position.y+14*i
		var n=minf(r.end.y-y,13.0)
		canvas.box(x,y,r.size.x,n,Color("ad6743") if i%2==0 else Color("c48150"))
		canvas.box(x,y,r.size.x,2,Color("e49a64"))
		canvas.box(x+4,y+5,4,4,Color("724137"))
		canvas.box(r.end.x-8,y+5,4,4,Color("724137"))
		canvas.box(x+19+(i%2)*11,y+8,18,2,Color("a55938"))

static func field(canvas,p:Vector2,f:float):
	var tl=p-Vector2(59,54)
	canvas.draw_rect(Rect2(tl-Vector2(3,2),Vector2(123,113)),Color("735037"))
	canvas.draw_rect(Rect2(tl,Vector2(117,107)),Color("b16c40"))
	for j in 4:
		canvas.box(tl.x+3,tl.y+3+j*26,111,20,Color("864e35"))
		canvas.box(tl.x+3,tl.y+3+j*26,111,3,Color("e5a55e"))
		for i in 5:
			var stage=clampi(1+int(f*4)+((i+j)%2),1,4)
			canvas.picture("world/rice"+str(stage),tl+Vector2(12+i*23,8+j*26),1.75)
	for e in [Vector2.ZERO,Vector2(116,0),Vector2(0,108),Vector2(116,108)]:post(canvas,tl+e)

static func grid(canvas,t:Model.Team):
	if canvas.zoom<0.20:return
	var top=canvas.game.cell(t.id,canvas.view.position)
	var end=canvas.game.cell(t.id,canvas.view.end)
	for x in range(top.x,end.x+1):
		for y in range(top.y,end.y+1):
			var tile=Vector2i(x,y)
			if not canvas.game.ground(t.id,tile):continue
			var p=canvas.game.spot(t.id,tile)
			if canvas.game.meadow and not canvas.game.vision(p):continue
			var ok=canvas.game.walkable(t,tile)
			var rect=Rect2(p-Vector2(31,31),Vector2(62,62))
			canvas.draw_rect(rect,Color("0e435626") if ok else Color("5b281242"))
			if ok:canvas.draw_rect(rect,Color("e7f8d96b"),false,1.5)
	if canvas.game.meadow:
		canvas.rim(t.base,Vector2.ONE*(690+76*t.level),Color("94d7ffb2"),4)
		for s in canvas.game.posts:
			if s.team==t.id:canvas.rim(s.p,Vector2.ONE*536,Color("94d7ffb2"),4)

static func ghost(canvas,t:Model.Team):
	if canvas.app.ui.blocked(canvas.app.mouse):return
	var k:String=canvas.app.placement
	if k=="wall":
		var tiles=canvas.app.wall_preview_tiles()
		if tiles.is_empty():return
		var tint=Color("6effb2") if canvas.app.site_issue=="" else Palette.DANGER
		for tile in tiles:
			var p=canvas.game.spot(t.id,tile)
			var rect=Rect2(p-Vector2(31,31),Vector2(62,62))
			canvas.draw_rect(rect,Color(tint,0.28))
			canvas.draw_rect(rect,tint,false,3)
			canvas.box(p.x-25,p.y-20,50,38,Color("697879b8"))
			canvas.box(p.x-25,p.y-20,50,5,Color("c7cec1c8"))
			for x in [p.x-17,p.x+7]:canvas.box(x,p.y-32,10,16,Color("879695d8"))
		var first=canvas.game.spot(t.id,tiles[0])
		canvas.label("墙段 %d 格 · %s"%[tiles.size(),Palette.R.cost_text(Palette.R.COST.wall)],first-Vector2(0,55),13,tint,1,1)
		return
	var c=canvas.app.build_tile()
	var sz=Palette.R.area(k)
	var p=canvas.game.spot(t.id,c,sz)
	var ok=canvas.app.site_issue==""
	var g=Color("6effb2") if ok else Palette.DANGER
	var rect=Rect2(p-Vector2(sz*32),Vector2(sz*64))
	canvas.draw_rect(rect.grow(1),Color(g,0.42))
	canvas.draw_rect(rect.grow(1),g,false,3)
	if Palette.R.MODEL.has(k):model(canvas,k,t.id,p,Color(g,0.78))
	elif k=="farm":field(canvas,p,0.55)
	else:wooden(canvas,rect.grow(-6))
	if k=="guard":canvas.rim(p,Vector2.ONE*(335+canvas.game.count(t,"beacon")*90),Color(1,1,1,0.56),3)
	if k=="bolt":
		beacon(canvas,p-Vector2(0,110),canvas.game.viewer)
		canvas.draw_dashed_line(p-Vector2(0,120),canvas.game.CENTER,Color("b5f7ffb8"),2.4,12.0)
	if k=="beacon":canvas.rim(p,Vector2.ONE*295,Color(1,1,1,0.5),3)
