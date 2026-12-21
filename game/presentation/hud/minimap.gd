extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func map_scale(hud)->Vector2:
	return Vector2(8192,8192)

static func map_box(hud)->Rect2:
	return Rect2(1080,34,180,126)

static func map_pos(hud,p:Vector2)->Vector2:
	var rect=hud._map_box()
	return rect.get_center()+(p/hud._map_scale())*rect.size

static func minimap(hud):
	var rect=hud._map_box()
	if hud.game.meadow:
		hud.draw_texture_rect(hud.game.map_image,rect,false)
		if not hud.game.no_fog:
			# The minimap keeps the terrain legible while hiding enemy movements.
			hud.draw_rect(rect,Color("0e2c3c3d"))
		for s in hud.game.posts:
			var a=hud._map_pos(s.p)
			var live=hud.game.vision(s.p)
			var col=Paint.R.TINT[s.team] if live and s.team>=0 else (Paint.GOLD if live and s.kind=="gold" else Color("aeb7a5"))
			if live:
				hud.gem(a,5.4,Paint.INK)
				hud.gem(a,4,col)
				if s.contested or s.progress>0:hud.rim(a,Vector2.ONE*(6+sin(hud.time*4)),Paint.DANGER,1.5)
			else:
				# Keep only a neutral outline while the point is outside current sight.
				hud.rim(a,Vector2.ONE*4.5,Color("b8c5aeaa"),1.4)
	else:
		hud.draw_rect(rect,Color("146078"))
		for t in hud.game.teams:
			var p=hud._map_pos(t.base)
			hud.cutbox(Rect2(p-Vector2(28,17),Vector2(56,34)),Color("70a562"),7)
	for t in hud.game.teams:
		var center=hud._map_pos(t.base)
		for b in t.buildings:
			if t.id!=hud.home.id and not hud.game.vision(b.p):continue
			var v=hud._map_pos(b.p)
			hud.box(v.x-1,v.y-1,3,3,Paint.R.FLAG[t.id])
		for u in t.people:
			if u.away or u.kind=="worker":continue
			if t.id!=hud.home.id and not hud.game.vision(u.p):continue
			var v=hud._map_pos(u.p)
			hud.box(v.x-1,v.y-1,3,3,Color.WHITE if hud.app.selection.has(u.id) else Paint.R.TINT[t.id])
		if t.id==hud.home.id or hud.game.vision(t.base):
			hud.gem(center,6,Paint.INK)
			hud.gem(center,4,Paint.R.TINT[t.id])
		if t.id==hud.home.id and not t.lord.away:hud.gem(hud._map_pos(t.lord.p),2,Color.WHITE)
	for m in hud.game.monsters:
		if hud.game.vision(m.p):hud.gem(hud._map_pos(m.p),3,Paint.DANGER)
	hud.draw_circle(rect.get_center(),6,Color("702958"))
	hud.gem(rect.get_center(),4,Color("ffa1cb"))
	var tl=hud._map_pos(hud.app.focus-Vector2(640,282)/hud.app.lens)
	var br=hud._map_pos(hud.app.focus+Vector2(640,198)/hud.app.lens)
	var frame=Rect2(tl,br-tl).intersection(rect)
	if frame.has_area():hud.draw_rect(frame,Color("fff6b6"),false,1.5)
	hud._add(rect,"map")

static func world_ui(hud):
	if hud.app.boxing:
		var a=(hud.app.box_from-hud.app.focus)*hud.app.lens+Vector2(640,360)
		var b=Rect2(a,hud.app.mouse-a).abs()
		hud.draw_rect(b,Color("86efc532"))
		hud.draw_rect(b,Color("143424c4"),false,3.0)
		hud.draw_rect(b,Color("b1ffcf"),false,1.5)
	if not hud.game.meadow:return
	for s in hud.game.posts:
		var p=(s.p-hud.app.focus)*hud.app.lens+Vector2(640,360)
		if p.y<101 or p.y>538 or p.x<56 or p.x>1224:continue
		if hud.app.lens>=0.24 and hud.game.vision(s.p):continue
		var c=Paint.R.TINT[s.team] if s.team>=0 else Paint.GOLD
		var pos=p-Vector2(0,36 if hud.app.lens>0.23 else 0)
		var width=66 if hud.app.lens<0.18 else 104
		hud.cutbox(Rect2(pos-Vector2(width/2,12),Vector2(width,25)),Paint.INK,4)
		hud.gem(pos-Vector2(width/2-9,0),5,c)
		var tag={"gold":Zh.MINE,"merc":Zh.CAMP,"watch":Zh.OUTLOOK,"relic":Zh.RELIC,"fort":Zh.FORT}.get(str(s.kind),Zh.POST)
		hud.label(tag if width==66 else Paint.R.NAME.get(str(s.kind),Zh.POST),pos+Vector2(5,5),14,c,1)
		if s.progress>0:hud.gauge(Rect2(pos.x-width/2,pos.y+13,width,6),s.progress,Paint.R.TINT[s.contender])
	if hud.game.phase==0 and hud.app.show_info and hud.app.hints_age<40 and hud.app.last_order!="capture":
		var target=hud.game.posts[hud.home.id]
		if target.team!=hud.home.id:
			var q=Vector2(640,360)+(target.p-hud.app.focus)*hud.app.lens
			var safe=Rect2(50,115,1180,390)
			if not safe.has_point(q):
				var mid=Vector2(640,318)
				var delta=q-mid
				var v=mid+delta/maxf(absf(delta.x)/485,absf(delta.y)/184)
				if absf(delta.x)>absf(delta.y)*0.5:v.x=640+signf(delta.x)*383
				if v.y>472 and v.x<348:v.y=472
				var towards=delta.normalized()
				hud.cutbox(Rect2(v-Vector2(56,15),Vector2(112,31)),Color("112234ee"))
				hud.icon("gold",v-Vector2(36,0),20)
				hud.label(Zh.GOLD_MINE,v+Vector2(9,5),15,Paint.GOLD,1)
				var arrow_at=v+towards*(24+38*absf(towards.x)+sin(hud.time*4)*3)
				hud.draw_colored_polygon(PackedVector2Array([arrow_at+towards*11,arrow_at+towards.orthogonal()*7,arrow_at-towards.orthogonal()*7]),Paint.GOLD)
				hud._add(Rect2(v-Vector2(56,15),Vector2(112,31)),"site"+str(hud.home.id))
