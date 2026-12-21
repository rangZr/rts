extends "res://game/app/controller.gd"
## Issue local and LAN orders through the active match session.
const Model=preload("res://game/domain/model/types.gd")
const R=preload("res://game/rules.gd")
const MatchState=preload("res://game/match.gd")
const Content=preload("res://game/content/catalog.gd")

func build_tile()->Vector2i:
	var sz=R.area(app.placement)
	return Vector2i(((app.mouse_world()-app.world.bases[app.world.viewer])/64.0-Vector2(sz)*0.5).round())

func cancel():
	app.placement=""
	app.site_issue=""
	app.flag_mode=false
	app.last_tile=Vector2i(100,100)

func act(k:String):
	# Retired TIDE4 construction actions have no interactive tools.
	if k in ["wall","gate","gate_toggle","gate_auto"]:
		cancel()
		return
	var t=app.world.teams[app.world.viewer]
	if k.begins_with("hero"):
		var hero_err=order(k)
		if hero_err!="":app.flow.problem(hero_err)
		return
	if k.begins_with("lord_item"):
		return
	if k.begins_with("cancel_train"):
		var cancel_err=order("cancel_train",int(k.trim_prefix("cancel_train")))
		if cancel_err!="":app.flow.problem(cancel_err)
		return
	if k==app.placement or (app.flag_mode and k=="rally"):
		cancel()
		return
	cancel()
	if Content.get_building_def(k)!=null or Content.get_landmark_def(k)!=null:
		var preview=app.world.economy.can(t,k)
		if preview!="":
			app.flow.problem(preview)
			return
		app.placement=k
		app.picking.clear_selection()
		if app.lens<0.30:app.camera.view(app.focus,app.START_ZOOM)
		if not app.world.meadow and not app.viewbox(-70.0).has_point(t.base):app.camera.view(app.camera.home_view(),app.START_ZOOM)
		app.audio.fx("select")
		return
	if k=="rally":
		app.flag_mode=true
		if not app.viewbox(-70.0).has_point(t.base):app.camera.view(app.camera.home_view(),app.START_ZOOM)
		app.audio.fx("select")
		return
	var err=order(k)
	if err!="":app.flow.problem(err)
	elif k in R.TROOPS:
		app.world.notice("兵营开始训练"+R.NAME[k],app.world.viewer)
	elif k in ["thunder","meteor"]:
		app.stats[3]=true
		if not Rect2(215,188,830,300).has_point(app.VIEW/2-app.focus_goal*app.zoom_goal):app.camera.view(Vector2(-386,156),0.54)
	elif k in R.SKILLS or k=="crown":
		app.world.notice(R.NAME[k]+"已升级",app.world.viewer)

func click_world():
	var m=app.mouse_world()
	var t=app.world.teams[app.world.viewer]
	if app.placement!="":
		var tile=build_tile()
		var err=app.world.construction.check_site(t,app.placement,tile)
		if err=="":err=order(app.placement,tile.x,tile.y)
		if err!="":
			app.flow.problem(err)
			return
		app.stats[1]=true
		app.error=""
		if not Input.is_key_pressed(KEY_SHIFT):cancel()
		else:app.last_tile=Vector2i(100,100)
		return
	if app.flag_mode:
		var err=order("rally",roundi(m.x),roundi(m.y))
		if err!="":app.flow.problem(err)
		else:cancel()
		return
	if app.world.meadow and app.lens<0.18:
		var nearest=app.world.field.closest_post(m,310)
		app.camera.view(nearest.p+app.FOOT if nearest!=null else m,app.START_ZOOM)
		return
	var found=app.picking.object_at(m)
	# Neutral guardians are combat entities attached to an interest point.  A
	# click on their silhouette should select the point itself so the HUD never
	# treats the internal `guardian` kind as a normal selectable object.
	if found!=null and found is Model.Monster and found.guardian:
		var guardian_post=null
		var guardian_post_id=int(found.post_id)
		for candidate in app.world.posts:
			if int(candidate.id)==guardian_post_id:
				guardian_post=candidate
				break
		if guardian_post!=null:found=guardian_post
	# Retired wall entities stay in the simulation compatibility layer, but can
	# no longer become a visible or interactive player selection.
	if found!=null and found.kind=="wall":
		app.picking.clear_selection()
		return
	if found!=null and found.team==app.world.viewer and (found is Model.Unit) and app.world.combat.can_select(found):
		var list=[found]
		app.picking.choose(list,app.add_pick,true)
		return
	if not app.add_pick:app.picking.clear_selection()
	if found!=null:
		app.selected=found
		app.context_ui=true
		app.audio.fx("select")
		if found.kind=="hall" and found.team==app.world.viewer:app.current_tab=3
		elif found.kind=="camp" and found.team==app.world.viewer:app.current_tab=2
	else:
		# Clicking open terrain closes the category tray and returns the compact
		# command strip shown before a building, troop, or technology category is
		# opened. World orders still work through right-click and drag selection.
		app.command_expanded=false
		app.context_ui=false
		if m.length()<175:app.menu.button("center")
		elif app.lens<0.25:app.camera.view(m,app.START_ZOOM)

func squad(op:String,x:int=0,y:int=0)->String:
	var ids=app.selection
	if op=="rallycamp" and app.selected!=null and app.selected.kind=="camp":ids=[app.selected.id]
	if ids.is_empty():
		app.flow.problem("先框选军队或领主")
		return "未选择"
	var args=PackedStringArray([op])
	for id in ids:args.append(str(id))
	var error_text=order("~".join(args),x,y)
	if error_text!="":app.flow.problem(error_text)
	else:
		app.last_order=op
		if op=="boss":app.stats[2]=true
	return error_text

func context(p:Vector2,from_map:=false):
	var actor=app.world.teams[app.world.viewer]
	if app.selected!=null and app.selected.team==app.world.viewer and app.selected.kind=="camp" and app.selection.is_empty():
		squad("rallycamp",roundi(p.x),roundi(p.y))
		return
	var nearby=app.picking.object_at(p,true)
	if (from_map or app.lens<0.2) and app.world.meadow:
		var s=app.world.field.closest_post(p,310)
		if s!=null:nearby=s
	if app.selection.is_empty():
		if nearby!=null and nearby.kind=="wanderer":
			var err=order("recruit",nearby.id)
			if err!="":app.flow.problem(err)
		elif nearby!=null and (nearby is Model.Objective):
			app.selected=nearby
			app.context_ui=true
			app.flow.problem("选择士兵后点击据点执行占领")
		else:app.flow.problem("先框选士兵或领主")
		return
	if p.length()<(415 if from_map else 180):
		app.menu.button("to_boss")
	elif nearby!=null and (nearby is Model.Objective):
		if not app.picking.has_soldier():
			app.flow.problem("需要至少一名士兵占领")
			return
		squad("capture",nearby.id)
	elif nearby!=null and (nearby is Model.Vital) and nearby.team!=app.world.viewer and nearby.kind!="worker":
		squad("attack",nearby.id)
	elif nearby!=null and (nearby is Model.Unit) and nearby.team==app.world.viewer:squad("follow",nearby.id)
	else:squad("march",roundi(p.x),roundi(p.y))

func order(k:String,x:int=0,y:int=0)->String:
	if app.connected:
		app.lan.issue(k,x,y)
		return ""
	return app.world.session.order(app.world.viewer,k,x,y).text
