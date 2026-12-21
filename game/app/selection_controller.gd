extends "res://game/app/controller.gd"
## Hit tests, selected IDs, control groups and focus commands.
const Model=preload("res://game/domain/model/types.gd")
const R=preload("res://game/rules.gd")

func object_at(m:Vector2,orders:=false):
	var radius=clampf(18/app.lens,31.0,100.0)
	var closest=null
	var distance=INF
	for t in app.world.teams:
		for u in t.people:
			if u.away or u.safe or u.hp<=0:continue
			if t.id!=app.world.viewer and not app.world.vision(u.p):continue
			if orders and (u.kind=="worker" or app.selection.has(u.id)):continue
			var d=m.distance_to(u.p-Vector2(0,25))
			if d<=radius+(14 if u.kind=="lord" else 0) and d+(24 if u.kind=="worker" else 0)<distance:
				closest=u
				distance=d+(24 if u.kind=="worker" else 0)
	for mob in app.world.monsters:
		var d=m.distance_to(mob.p-Vector2(0,27))
		if d<=maxf(48,radius) and d<distance and app.world.vision(mob.p):
			distance=d
			closest=mob
	if closest!=null:return closest
	for w in app.world.teams[app.world.viewer].wanderers:
		if m.distance_to(w.p-Vector2(0,32))<maxf(43,radius):return w
	if app.world.meadow:
		var point=app.world.field.closest_post(m+Vector2(0,32),150 if app.lens>0.23 else 217)
		if point!=null:return point
		if app.lens>0.23:
			var badge=app.world.field.closest_post(m+Vector2(0,178),maxf(60,72/app.lens))
			if badge!=null:return badge
	for t in app.world.teams:
		if t.id!=app.world.viewer and not app.world.vision(m):continue
		var b=t.occupied.get(app.world.cell(t.id,m))
		if b and (b is Model.Building):return b
		for site in t.buildings:
			if absf(site.p.x-m.x)<R.area(site.kind).x*30 and m.y<site.p.y and m.y>site.p.y-92:return site
	return null

func clear_selection():
	app.selected=null
	app.selection.clear()
	app.context_ui=false

func prune_selection():
	var old=app.selection.size()
	for id in app.selection.duplicate():
		var obj=app.world.lookup.get(id)
		if obj==null or not app.world.combat.can_select(obj):app.selection.erase(id)
	if old>0 and app.selection.size()!=old:
		app.selected=app.world.lookup.get(app.selection[0]) if app.selection.size()>0 else null
		if app.selection.is_empty():app.context_ui=false
	if app.selected==null:return
	if (app.selected is Model.Vital) and app.selected.hp<=0:clear_selection()
	elif app.selected!=null and app.selected.kind=="wanderer" and not app.world.teams[app.world.viewer].wanderers.has(app.selected):clear_selection()
	elif app.selected!=null and app.selected.team!=app.world.viewer and not (app.selected is Model.Objective) and not app.world.vision(app.selected.p):clear_selection()

func choose(units:Array,add:bool,toggle:bool):
	app.actions.cancel()
	if not add:clear_selection()
	for u in units:
		if not app.world.combat.can_select(u) or u.team!=app.world.viewer:continue
		if app.selection.has(u.id):
			if toggle:app.selection.erase(u.id)
		elif app.selection.size()<64:app.selection.append(u.id)
	if app.selection.is_empty():
		clear_selection()
		return
	app.selected=app.world.lookup.get(app.selection[0])
	app.context_ui=true
	app.audio.fx("select")

func box_select():
	var box=Rect2(app.box_from,app.mouse_world()-app.box_from).abs().grow(4/maxf(0.18,app.lens))
	var units=[]
	for u in app.world.teams[app.world.viewer].people:
		if app.world.combat.can_select(u) and (box.has_point(u.p-Vector2(0,23)) or box.has_point(u.p)):units.append(u)
	choose(units,app.add_pick,false)

func has_soldier()->bool:
	for id in app.selection:
		var u=app.world.lookup.get(id)
		if u!=null and u.kind in R.TROOPS:return true
	return false

func focus_selected():
	var p=Vector2.ZERO
	var n=0
	for id in app.selection:
		var u=app.world.lookup.get(id)
		if u!=null:
			p+=u.p
			n+=1
	if n>0:app.camera.view(p/n+app.FOOT,maxf(app.lens,0.65))
	elif app.selected!=null:app.camera.view(app.selected.p,maxf(app.lens,0.65))

func closest_objective():
	if not app.world.meadow:return null
	var best=INF
	var dest=null
	var origin=app.selected.p if app.selected!=null else app.world.bases[app.world.viewer]
	for s in app.world.posts:
		if s.team==app.world.viewer:continue
		var d=s.p.distance_to(origin)
		if d<best:
			best=d
			dest=s
	return dest

func focus_post():
	var dest=closest_objective()
	if dest!=null:app.camera.view(dest.p+app.FOOT,0.64)
	else:app.flow.problem("已控制所有据点")

func group(n:int,save:bool):
	if save:
		if app.selection.is_empty():
			app.groups.erase(n)
		else:
			app.groups[n]=app.selection.duplicate()
			app.world.notice("编组 %d · %d 人"%[n,app.selection.size()],app.world.viewer)
		return
	if not app.groups.has(n):
		app.flow.problem("框选部队后按 Ctrl + %d 保存编组"%n)
		return
	var list=[]
	for id in app.groups[n]:
		var u=app.world.lookup.get(id)
		if u!=null:list.append(u)
	choose(list,false,false)
	var now=Time.get_ticks_msec()
	if app.group_key==n and now-app.group_time<440:focus_selected()
	app.group_key=n
	app.group_time=now
