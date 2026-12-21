@tool
extends RefCounted
const Model=preload("res://game/domain/model/types.gd")
const Palette=preload("res://game/presentation/theme/palette.gd")

static func monster(canvas,m:Model.Monster):
	var p:Vector2=m.p
	if m.warn>0:
		var f=clampf(m.warn/maxf(0.01,m.duration),0.0,1.0)
		canvas.rim(p,Vector2(74,41),Palette.DANGER,4.0)
		canvas.rim(p,Vector2(74,41)*maxf(0.1,f),Color("ffce7a"),4.0)
		canvas.label("!",p-Vector2(0,26),32,Color("fff574"),1,4)
		return
	var frame=int(m.age*9)
	var tint=Color("ff9977") if m.flash>0 else Color.WHITE
	var attack=m.strike>0
	if m.guardian:
		var type=int(m.guardian_type)
		# Temporary neutral guardian stand-ins use the existing small monster
		# sprites. This keeps the silhouette distinct from player troops while
		# avoiding a second asset family until dedicated guardian art is added.
		var model=["slime_king","watcher_eye","slime_king"][type%3]
		var tint_guard=Color("ffd58a") if m.flash<=0 else Palette.DANGER
		canvas.oval(p,Vector2(28,10),Color("13123865"))
		canvas.anim("sea/"+model+("_attack" if attack else "_idle"),p-Vector2(0,8),Vector2(32,32),frame,1.18,Vector2(0.5,1),false,tint_guard)
		canvas.gem(p-Vector2(0,42),3.5,Color("ffd58a"))
	elif m.kind=="tentacle":
		arm(canvas,p,3.0,frame,attack,false,tint)
	else:
		if m.kind=="invasion":
			canvas.anim(str(m.team)+"/warrior_"+("attack1" if attack else "run"),p,Vector2(192,192),frame,0.85,Vector2(0.5,0.70),m.p.x>m.home.x,tint)
		else:
			var model="slime_king" if m.kind=="slime" else "watcher_eye"
			var yy=7*sin(canvas.time*4+m.id)
			canvas.oval(p,Vector2(28,10),Color("13123865"))
			if not canvas.game.ground(m.target,canvas.game.cell(m.target,p)):canvas.rim(p,Vector2(27,11),Color("abf2efae"),3)
			canvas.anim("sea/"+model+("_attack" if attack else "_idle"),p-Vector2(0,8+yy),Vector2(32,32),frame,2.1,Vector2(0.5,1),m.p.x>m.home.x,tint)
	canvas.gauge(Rect2(p-Vector2(29,88),Vector2(58,8)),float(m.hp)/m.max,Palette.DANGER)

static func star(canvas,p:Vector2,c:Color,r:float):
	canvas.box(p.x-r,p.y-1,2*r,3,c)
	canvas.box(p.x-1,p.y-r,3,2*r,c)
	canvas.box(p.x-1,p.y-1,3,3,Color.WHITE)

static func arm(canvas,p:Vector2,s:float,frame:int,attack:bool,flip:bool,tint:Color):
	var key="sea/kraken_tentacle_"+("attack" if attack else "idle")
	if canvas.game.phase>=2:key+="_enraged"
	var y=24.0
	foam(canvas,p,10*s)
	var dst=Rect2(p-Vector2(16,y)*s,Vector2(32*s,y*s))
	if flip:dst.size.x=-dst.size.x
	canvas.cut(key,dst,Rect2(posmod(frame,6 if attack else 4)*32,0,32,y),tint)
	lip(canvas,p,9*s)

static func foam(canvas,p:Vector2,r:float):
	canvas.oval(p,Vector2(r*1.09,r*0.28),Color("094369"))
	canvas.rim(p,Vector2(r*1.08,r*0.30),Color("89ede6"),5.0,0.72,canvas.time*1.8+p.x)
	canvas.rim(p,Vector2(r*1.2,r*0.39),Color("57cde0aa"),4.0,0.5,-canvas.time*1.3)

static func lip(canvas,p:Vector2,r:float):
	for j in 2:
		for i in 16:
			var x=(i/15.0*2-1)*r
			var y=(sin(i*1.8+canvas.time*4+j)*0.04+0.06*j+0.04)*r
			canvas.box(p.x+x-4,p.y+y-6,9+0.13*r,9,Color("1e739c") if j==0 else Color("246084"))
	for i in 21:
		var t=(i+floorf(canvas.time*5))/21.0
		var a=TAU*t
		var v=p+Vector2(cos(a)*r,sin(a)*r*0.25)
		if sin(a)>0 or absf(cos(a))>0.85:
			canvas.box(v.x,v.y,r*0.19,4,Color("e4fcf9") if i%3 else Color("64d8de"))

static func kraken(canvas):
	var rage=canvas.game.phase>=2
	var hit=canvas.game.red_flash>0
	var f=int(canvas.time*8)
	var tint=Color("fff2dd") if not hit else Color(1.26,1.12,1.08)
	var p=Vector2(0,29+roundf(sin(canvas.time*2.8)*6))
	for j in 5:
		var rr=125+j*33+sin(canvas.time*2+j*3)*6
		canvas.rim(Vector2.ZERO,Vector2(rr,rr*0.54),Color("6dd5e54c") if not rage else Color("ff86ae62"),5,0.62,1.25*canvas.time+j*2.6)
	if canvas.boss_age>1.45 and canvas.game.winner>=0:return
	var attack=f%53<7
	for j in range(2):
		var dir=1 if j==1 else -1
		var foot=Vector2(dir*124,-34+sin(canvas.time*2+j)*5)
		arm(canvas,foot,4.0+(0.5 if rage else 0.0),int(canvas.time*5+j*12),attack,dir>0,tint)
	var key="sea/kraken_"+("attack" if attack else "idle")
	if rage:key+="_enraged"
	var cnt=6 if attack else 4
	if canvas.game.winner>=0:
		key="sea/kraken_death"
		cnt=6
		f=mini(5,int(canvas.boss_age*5))
		p.y+=minf(1.0,canvas.boss_age)*58
	foam(canvas,p,96)
	var scale_factor=5.7
	canvas.cut(key,Rect2(p-Vector2(24,36)*scale_factor,Vector2(48,36)*scale_factor),Rect2(posmod(f,cnt)*48,0,48,36),tint)
	lip(canvas,p,76)
	for j in range(2):
		var dir=1 if j==1 else -1
		var foot=Vector2(dir*108,68+sin(canvas.time*3+1.5*j)*6)
		arm(canvas,foot,4.4,int(canvas.time*5+j*17),int(canvas.time*2+j)%11==0,dir<0,tint)
	if canvas.game.winner<0:
		for i in 21:
			var q=canvas.time*(0.75+fmod(i,0.5))+i*7.591
			var rad=118+38*sin(i*6.5+canvas.time*1.1)
			var v=Vector2(cos(q)*rad,sin(q)*rad*0.58+24+sin(q)*23)
			if v.y<0 and absf(v.x)<87:continue
			canvas.box(v.x,v.y,4+(i%3)*2,4,Color("b3eff5d9"))

static func storm(canvas):
	var c:Vector2=canvas.game.storm
	canvas.oval(c,Vector2(145,102),Color("36376963"))
	for i in 9:
		canvas.rim(c,Vector2(37+i*12,21+i*9),Color("af8cf39c"),4,0.50,canvas.time*3+i*1.15)
	canvas.label("风暴  航速减缓",c-Vector2(0,115),18,Color("e6c8ff"),1,3)

static func charging(canvas,t:Model.Team):
	var s=t.cast
	var p:Vector2=s.origin.p-Vector2(0,138)
	var f=1.0-s.time/s.total
	var key="lightning_windup" if s.kind=="thunder" else "fire_windup"
	canvas.anim("magic/"+key,p,Vector2(64,64),int(canvas.time*10),2.6+f*1.6)
	for j in 9:
		var a=canvas.time*4+j*TAU/9
		var v=Vector2.from_angle(a)*(62-f*44)
		canvas.gem(p+v,4,Palette.R.TINT[t.id])
	var color=Color(Palette.R.TINT[t.id],0.66)
	canvas.draw_dashed_line(p,canvas.game.CENTER,color,2.0,14.0)
	canvas.gauge(Rect2(p.x-55,p.y-74,110,12),f,Palette.GOLD)
	canvas.label(Palette.R.NAME[s.kind]+" %.1f"%s.time,p-Vector2(0,81),18,Palette.R.TINT[t.id],1,3)

static func projectiles(canvas):
	for s in canvas.game.shots:
		var p:Vector2=s.p
		if not canvas.view.has_point(p):continue
		var team_col=Palette.R.TINT[s.team]
		var v:Vector2=(s.end-s.start).normalized()
		if s.kind in ["meteor","thunder","auto","echo"]:
			var big=s.kind in ["meteor","thunder"]
			var tint=Color("ff914a") if s.kind=="meteor" else Color("8de9fc")
			var span=118.0 if big else 52.0
			for j in 7:
				var r=float(j)/7.0
				var trail=p-v*r*span
				var width=(1.0-r)*(17.0 if big else 7.0)
				canvas.draw_line(trail,trail-v*span/7.0,Color(team_col,0.7-r*0.58),width)
				if s.kind=="thunder":
					canvas.draw_line(trail,trail-v*span/7.0+v.orthogonal()*sin(canvas.time*59+j)*8,Color.WHITE,2.5)
				if j%2==0:star(canvas,trail+v.orthogonal()*sin(canvas.time+j*47)*9,tint,4.5-r*3)
			var key="fireball" if s.kind=="meteor" else "spark_orb"
			canvas.draw_set_transform(p,v.angle())
			canvas.anim("magic/"+key,Vector2.ZERO,Vector2(64,64),int(canvas.time*12),2.2 if big else 1.0)
			canvas.draw_set_transform(Vector2.ZERO)
			if big:
				star(canvas,p,Color.WHITE,9)
				canvas.label(Palette.R.LORDS[s.team],p-Vector2(0,58),20,team_col,1,4)
		else:
			canvas.draw_line(p-v*27,p,team_col,4)
			canvas.draw_line(p-v*15,p,Color.WHITE,2)
			canvas.gem(p,4,Color.WHITE)

static func fx(canvas):
	for e in canvas.game.effects:
		var p:Vector2=e.p
		if not canvas.view.has_point(p):continue
		var f=clampf(e.age/e.life,0.0,0.9999)
		var col=Palette.R.TINT[e.team] if e.team>=0 else Palette.FOAM
		match e.kind:
			"ring":
				canvas.rim(p,Vector2(66,33)*(f+0.33),Color(col,1.0-f),4)
				for i in 7:
					star(canvas,p+Vector2.from_angle(TAU/7*i)*(10+f*56),Palette.GOLD,4.0*(1.0-f))
			"gain":
				if canvas.zoom<0.48:continue
				var v=p-Vector2(0,f*43)
				canvas.icon(["gold","wood","ore","food"][e.team],v-Vector2(16,0),22)
				canvas.label(e.text,v+Vector2(0,6),18,Color(Palette.FOAM,1.0-f*0.6),0,3)
			"damage","crit":
				var big=e.kind=="crit"
				canvas.label(e.text,p-Vector2(0,80*f),34 if big else 23,col,1,5)
			"burst","splash":
				canvas.anim("world/explosion_01" if e.kind=="burst" else "world/water_splash",p,Vector2(192,192),int(f*8),1.4)
			"bolt":
				canvas.anim("magic/lightning_strike",p-Vector2(0,40),Vector2(64,64),int(f*10),4.6)
			"dust":
				canvas.anim("world/dust_01",p,Vector2(64,64),int(f*8),1.15)
			"coin":
				var v=e.p.lerp(e.end,f)-Vector2(0,65+70*sin(f*PI))
				canvas.icon("gold",v,32)
			"limb":
				arm(canvas,p,2.7,int(f*6),true,p.x>0,Color.WHITE)
			"breaker":
				var e_radius=138+4*sin(f*16)
				canvas.oval(p,Vector2(e_radius,e_radius*0.95),Color("ff653427"))
				canvas.rim(p,Vector2.ONE*e_radius,Palette.DANGER,4.5)
				canvas.rim(p,Vector2.ONE*e_radius*(1-f),Palette.GOLD,3.5)
				canvas.label("!",p-Vector2(0,40),38,Color("fff0b0"),1,4)
			"heal":
				canvas.anim("world/heal_effect",p-Vector2(0,35),Vector2(192,192),int(f*11),0.8)
			"hit":
				for j in 6:
					var n=Vector2.from_angle(TAU*j/6+f*0.11)
					canvas.draw_line(p+n*f*28,p+n*(10+f*37),Color(col,1-f),4)
				star(canvas,p,Color.WHITE,7*(1.0-f))
