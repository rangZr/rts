@tool
extends RefCounted
const Model=preload("res://game/domain/model/types.gd")
const Palette=preload("res://game/presentation/theme/palette.gd")
const FxRenderer=preload("res://game/presentation/render/fx_renderer.gd")
const Visuals=preload("res://game/content/visuals.gd")

static func person(canvas,t:Model.Team,u:Model.Unit):
	var p:Vector2=u.p
	if u.kind=="lord":
		rider(canvas,u)
		if u.hp<u.max:canvas.gauge(Rect2(p.x-28,p.y-93,56,7),float(u.hp)/u.max,Palette.R.TINT[u.team])
		return
	var worker=u.kind=="worker"
	var base="worker" if worker else Palette.R.PERSON[u.kind]
	var s=0.65 if worker else 0.68
	var source="pawn_"+u.anim if worker else base+"_"+u.anim
	if u.anim=="attack":
		source={"warrior":"warrior_attack1","archer":"archer_shoot","monk":"monk_heal","lancer":"lancer_right_attack"}[base]
	var sprite_key=unit_sprite_key(t,u,source)
	var long_pike=sprite_key.get_file().begins_with("lancer_")
	var scale_s=Vector2(320,320) if long_pike else Vector2(192,192)
	var draw_scale=s
	var offset=Vector2(0.5,0.62 if long_pike else 0.70)
	var generated_unit:=sprite_key.begins_with("generated_units/")
	var generated_row:=generated_direction_row(u) if generated_unit else 0
	if generated_unit:
		# The replacement troop art is rendered at half of the resident scale so
		# its larger source silhouette fits the established unit footprint.
		scale_s=Vector2(192,192)
		draw_scale=s*0.5
		offset=Vector2(0.5,0.70)
	# Use the actual imported atlas height for dedicated race art. Orc sheets are
	# authored at 2x HD (384px cells) and rendered at half scale so the world
	# footprint stays identical to the 192px fallback sheets.
	if int(t.race)==2 and not generated_unit:
		var sheet=canvas.tex(sprite_key)
		if sheet!=null and sheet.get_height()>0:
			var cell_size=float(sheet.get_height())
			scale_s=Vector2(cell_size,cell_size)
			draw_scale=s*192.0/cell_size
			offset=Vector2(0.5,0.70 if cell_size<=192.0 else 0.70)
	var tint=Color.WHITE
	if u.kind=="raider":tint=Color("ffc8bc")
	if u.kind=="mage":tint=Color("cec6ff")
	if t.race!=0:tint=tint.lerp(Palette.R.RACE_TINT[t.race],0.14)
	if u.hurt>0:tint=Palette.DANGER
	var f=int((u.anim_time if canvas.app.screen!="title" else canvas.time+u.id)*10)
	canvas.oval(p-Vector2(0,3),Vector2(18,6),Color("12295036"))
	canvas.anim(sprite_key,p,scale_s,f,draw_scale,offset,(u.face<0) if not generated_unit else false,tint,generated_row)
	if not worker and u.kind in Palette.R.TROOPS:canvas.gem(p-Vector2(0,67),3.0,Palette.R.RACE_TINT[t.race])
	if u.kind=="mage":
		canvas.anim("magic/arcane_windup",p+Vector2(17*u.face,-34),Vector2(64,64),int(canvas.time*12),0.62)
	if u.kind=="raider":canvas.gem(p-Vector2(0,56),4,Color("ffb975"))
	if u.hp<u.max:canvas.gauge(Rect2(p.x-20,p.y-74,40,6),float(u.hp)/u.max,Palette.R.TINT[u.team])
	if u.kind!="worker" and not t.lord.away and u.p.distance_to(t.lord.p)<190 and not t.threats.is_empty():
		FxRenderer.star(canvas,p+Vector2(-12,-65),Palette.GOLD,3.0)

static func unit_sprite_key(t:Model.Team,u:Model.Unit,source:String)->String:
	if u.kind=="worker":return Visuals.worker_sheet(t.race,t.id,source)
	var supplied=Visuals.unit_sheet(u.content_id)
	if t.race!=0 or supplied!=Visuals.Catalog.get_unit_def(u.content_id).visual_id:return supplied
	var team_sheet=str(t.id)+"/"+source
	if ResourceLoader.exists("res://art/"+team_sheet+".png"):return team_sheet
	return supplied

static func generated_direction_row(u:Model.Unit)->int:
	var delta:=Vector2.ZERO
	var path=u.path
	if path is PackedVector2Array and path.size()>0:
		delta=path[0]-u.p
	elif u.target is Vector2:
		delta=u.target-u.p
	if delta.length_squared()<4.0:
		delta=Vector2(float(u.face),0)
	# Generated rows are front, back, left, right. Positive screen Y is the
	# front-facing row, negative screen Y is the back-facing row.
	if absf(delta.x)>absf(delta.y):return 2 if delta.x<0 else 3
	return 1 if delta.y<0 else 0

static func elf_unit_name(kind:String)->String:
	return {"sword":"swordsman","bow":"ranger","spear":"guardian",
		"monk":"priest","mage":"mage","raider":"rogue"}.get(kind,"swordsman")

static func death_sprite(canvas,corpse:Model.Corpse)->bool:
	var death=corpse.death
	if death==null:return false
	var source=str(death.source)+"_death"
	var team=int(death.team)
	if team<0 or team>3:return false
	var age=float(corpse.age)
	var race=int(death.race)
	var kind=str(corpse.kind)
	var key=str(team)+"/"+source
	var frame_count=8
	var duration=0.8
	if race==1 and kind!="worker":
		key="elf/"+elf_unit_name(kind)+"_death"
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
	var sheet=canvas.tex(key)
	if race==2 and sheet!=null and sheet.get_height()>0:
		cell=Vector2(sheet.get_height(),sheet.get_height())
		draw_scale=0.68*192.0/float(sheet.get_height())
	elif source.begins_with("lancer_") and not key.begins_with("elf/") and not key.begins_with("orc/"):
		cell=Vector2(320,320)
		offset=Vector2(0.5,0.62)
	elif sheet!=null and sheet.get_height()>192:
		cell=Vector2(320,320)
		offset=Vector2(0.5,0.62)
	canvas.anim(key,corpse.p,cell,frame,draw_scale,offset,int(death.face)<0,Color.WHITE)
	return true

static func rider(canvas,u:Model.Unit):
	var p:Vector2=u.p
	var t:int=u.team
	if t==canvas.game.viewer and not canvas.app.selection.has(u.id):
		canvas.oval(p,Vector2(48,16),Color("17407865"))
		canvas.rim(p,Vector2(44,15),Color("f8dd88"),4)
		canvas.rim(p,Vector2(40,12),Palette.R.FLAG[t],3)
	var row:int=u.riding
	var f:int=int(canvas.time*6+u.id)%4
	if u.walk:
		row+=3 if row<10 else 2
		f=int(canvas.time*11)%8
	var flip=row in [5,8]
	var side=-1 if flip else 1
	var sz=1.26
	var bounce=roundf(sin(f*1.57)*2) if u.walk else 0.0
	var rider_base=p+Vector2((-6 if not flip else 6) if row<10 else 0,-45+bounce)
	if row<10:
		var cloak=PackedVector2Array([rider_base+Vector2(0,-17),rider_base+Vector2(-21*side,2),rider_base+Vector2(-32*side,12),rider_base+Vector2(9*side,10)])
		canvas.draw_colored_polygon(cloak,Palette.R.FLAG[t])
	canvas.anim("world/horse",p,Vector2(80,64),f,sz,Vector2(0.5,1),false,Color.WHITE,row)
	# Small plated surcoat drawn on the mount's saddle, with a separate head anchor.
	var helm=Color("bdd8df")
	var shade=Color("7696af")
	var sash=Palette.R.FLAG[t]
	var head=rider_base+Vector2(0,-14)
	canvas.draw_set_transform(rider_base.round(),0,Vector2(side,1))
	canvas.cutbox(Rect2(-12,-10,23,24),Palette.INK,4)
	canvas.cutbox(Rect2(-10,-9,19,21),sash.darkened(0.20),3)
	canvas.box(-8,-6,12,15,sash)
	canvas.box(-5,-6,4,13,Color("ffe493"))
	canvas.box(-9,6,18,5,Color("633f38"))
	canvas.box(-1,6,6,5,Palette.GOLD)
	canvas.cutbox(Rect2(-16,-8,13,12),Palette.INK,3)
	canvas.cutbox(Rect2(-14,-7,10,9),helm,2)
	canvas.box(-12,-6,6,3,Color.WHITE)
	canvas.box(-14,0,10,3,shade)
	canvas.cutbox(Rect2(7,-3,12,8),Palette.INK,2)
	canvas.box(9,-1,8,4,helm)
	canvas.cutbox(Rect2(-13,-24,26,20),Palette.INK,5)
	canvas.cutbox(Rect2(-11,-22,22,17),helm,4)
	canvas.box(-10,-19,4,11,shade)
	canvas.box(-6,-21,9,3,Color("fbfff0"))
	canvas.box(-6,-10,15,4,shade)
	if row<14:
		canvas.box(-3,-16,15,7,Palette.INK)
		canvas.box(3,-15,3,3,Palette.GOLD)
		canvas.box(9,-15,2,3,Palette.GOLD)
		canvas.box(6,-16,2,10,shade)
	else:canvas.box(-2,-22,5,15,shade)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.crown(head-Vector2(0,12),0.86)
	if t==canvas.game.viewer and canvas.app.screen!="title":
		var n=head-Vector2(0,41+sin(canvas.time*4)*4)
		canvas.draw_colored_polygon(PackedVector2Array([n-Vector2(9,0),n+Vector2(9,0),n+Vector2(0,10)]),Palette.GOLD)
		if canvas.app.show_names:canvas.label("领主",n-Vector2(0,6),16,Palette.GOLD,1,3)

static func wanderer(canvas,t:Model.Team,w:Model.Site):
	var p:Vector2=w.p
	canvas.anim("0/pawn_idle",p,Vector2(192,192),int(canvas.time*8)+w.id,0.64,Vector2(0.5,0.7),w.id%2==0,Color("e4ceb5"))
	if t.id==canvas.game.viewer and canvas.app.screen!="title":
		var q=p-Vector2(0,59+sin(canvas.time*3+w.id)*4)
		canvas.draw_circle(q,13,Palette.INK)
		canvas.icon("gold",q,21)
		if w==t.recruit:canvas.rim(q,Vector2(16,16),Palette.GOLD,3)
