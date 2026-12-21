@tool
extends "res://game/paint.gd"
const UnitRenderer=preload("res://game/presentation/render/unit_renderer.gd")
const BuildingRenderer=preload("res://game/presentation/render/building_renderer.gd")
const FxRenderer=preload("res://game/presentation/render/fx_renderer.gd")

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
		if view.has_point(Vector2.ZERO):FxRenderer.kraken(self)
		if game.storm_time>0:FxRenderer.storm(self)
		return
	if layer==2:
		FxRenderer.projectiles(self)
		FxRenderer.fx(self)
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
				if not UnitRenderer.death_sprite(self,corpse):
					oval(corpse.p,Vector2(16,6),Color("15192c88"))
					gem(corpse.p-Vector2(0,5),3.5,Color("b6a5c766"))
	var list=[]
	var detail=zoom>0.19
	if app.placement!="":BuildingRenderer.grid(self,game.teams[game.viewer])
	for s in game.posts:
		if not view.has_point(s.p):continue
		list.append([s.p.y+40,5,s,null])
		if app.screen!="title":BuildingRenderer.plot(self,s)
	for t in game.teams:
		if view.intersects(Rect2(t.base-Vector2(665,414),Vector2(1330,828))):
			for dec in t.objects:
				if view.has_point(dec.p):list.append([dec.p.y,0,dec,t])
			if detail:BuildingRenderer.sheep(self,t)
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
		if t.flagged and game.vision(t.flag):BuildingRenderer.flag(self,t.flag,t.id,1.0)
	for m in game.monsters:
		if m.guardian and view.has_point(m.p) and game.vision(m.p):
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
			0:BuildingRenderer.tree(self,obj)
			1:
				BuildingRenderer.building(self,t,obj)
				if focus and obj.rally!=null:
					draw_dashed_line(obj.p,obj.rally,Color("ffeeada8"),3.0,16.0)
					BuildingRenderer.flag(self,obj.rally,t.id,1.0)
			2:
				if detail:UnitRenderer.person(self,t,obj)
				else:gem(obj.p,5.0/zoom,R.TINT[t.id])
			3:UnitRenderer.wanderer(self,t,obj)
			4:FxRenderer.monster(self,obj)
			5:BuildingRenderer.landmark(self,obj)
	for t in game.teams:
		if t.cast!=null:FxRenderer.charging(self,t)
		if app.screen!="title" and (t.id==game.viewer or game.vision(t.base)) and view.has_point(t.base):
			if zoom<0.51:BuildingRenderer.pennant(self,t,t.base+Vector2(0,-261 if t.id<2 else -130),zoom)
			elif t.id!=game.viewer or app.show_names:BuildingRenderer.pennant(self,t,game.economy.first(t,"hall").p-Vector2(0,160),zoom)
	if app.placement!="":BuildingRenderer.ghost(self,game.teams[game.viewer])
	if app.screen!="title" and app.flag_mode:
		var v=app.mouse_world()
		BuildingRenderer.flag(self,v,game.viewer,0.78)
		rim(v,Vector2(118,62),Color("fff2b6ca"),4)

# Place the four heraldic companies on the title screen without creating match units.
func _title_guards():
	for t in game.teams:
		var side=R.SIDES[t.id]
		var p=Vector2(-516*side,257 if t.id<2 else -222)/zoom
		BuildingRenderer.model(self,"guard",t.id,p+Vector2(-112*side,-56),Color.WHITE)
		BuildingRenderer.flag(self,p+Vector2(-52*side,18),t.id,1.25)
		var rider=t.lord.drawing_copy()
		rider.p=p+Vector2(13*side,-21)
		rider.riding=0 if side==1 else 5
		UnitRenderer.rider(self,rider)
		for j in 3:
			if 7+j>=t.people.size():continue
			var soldier=t.people[7+j].drawing_copy()
			soldier.face=side
			soldier.p=p+Vector2((85+abs(j-1)*23)*side,(j-1)*51)
			UnitRenderer.person(self,t,soldier)
