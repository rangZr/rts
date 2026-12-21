extends "res://game/app/controller.gd"
const Screen=preload("res://game/app/screen_state.gd")
## Drive the menu, setup, battle and results in their original frame order.
const R=preload("res://game/rules.gd")
const MatchState=preload("res://game/match.gd")
const HudInputs=preload("res://game/app/hud_inputs.gd")

func reset_flags():
	app.pan=false
	app.mini_pan=false
	app.placement=""
	app.flag_mode=false
	app.selected=null
	app.last_tile=Vector2i(100,100)
	app.last_kind=""
	app.site_issue=""
	app.error=""
	app.press_action=""
	app.modal=""
	app.after=0.0
	app.current_tab=1
	app.choosing=false
	app.boxing=false
	app.selection.clear()
	app.groups.clear()
	app.group_time=-1000
	app.group_key=-1
	app.context_ui=false
	app.command_expanded=false
	app.last_order=""
	app.hints_age=0.0
	app.night_mix=0.0
	app.aim_tracking=false
	app.stats=[false,false,false,false]
	app.show_names=false
	app.pause_back=""

func start(variant:int,seed_num:=0,networked:=false,race_no:=-1):
	reset_flags()
	app.map_id=0
	if race_no>=0:app.race_select=clampi(race_no,0,3)
	if networked:app.map_id=0
	app.world=MatchState.new(variant,seed_num,app.map_id,app.race_select)
	app.world.session.resolved.connect(app.actions.resolved)
	app.connected=networked
	app.lag_warning=0.0
	if app.connected:
		app.world.viewer=app.lan.slot
		app.world.humans=app.lan.mask
		if app.world.meadow:
			app.world.visibility.reset_viewer()
		app.lan.status="playing"
	else:
		app.lan.close()
		app.get_node("Archipelago").configure(app.world)
	app.screen=Screen.BATTLE
	if variant==2:
		app.camera.view(Vector2(0,80),0.58,true)
		app.show_names=false
		app.world.notice("终焉试炼 · 预判命中，抢下最后一击")
	else:
		app.camera.view(app.camera.home_view(),app.START_ZOOM,true)
		app.world.notice(R.LORDS[app.world.viewer]+" · "+R.MAPS[app.map_id],app.world.viewer)
	app.world.intro=false
	app.get_node("Archipelago").connect_layers(app)
	app.ui.reset()
	app.audio.fx("finish")

func title():
	app.lan.close()
	app.connected=false
	reset_flags()
	# Every mode starts on the single supported land map.
	app.map_id=0
	app.world=MatchState.new(0,0,app.map_id,app.race_select)
	app.screen=Screen.TITLE
	app.camera.view(Vector2.ZERO,0.43,true)
	app.get_node("Archipelago").connect_layers(app)
	app.ui.reset()

func process(dt):
	dt=minf(dt,0.20)
	app.lobby.poll_lan(dt)
	app.error_timer=maxf(0.0,app.error_timer-dt)
	if app.error_timer<=0:app.error=""
	if app.screen==Screen.TITLE:
		app.sea_time+=dt
		app.focus_goal=Vector2(16.0*sin(app.sea_time*0.12),8.0*cos(app.sea_time*0.18))
		if app.modal=="":app.audio.track("harbour")
	elif app.screen==Screen.BATTLE and (app.modal=="" or app.connected):
		app.sea_time+=dt
		var v=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		v+=Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))
		if app.edge_scroll and not app.pan and not app.mini_pan and not app.choosing and app.placement=="" and not app.flag_mode and Rect2(Vector2.ZERO,app.VIEW).has_point(app.mouse) and not app.ui.blocked(app.mouse) and app.get_window().has_focus():
			var edge=Vector2.ZERO
			if app.mouse.x<app.EDGE_SCROLL:edge.x=-pow((app.EDGE_SCROLL-app.mouse.x)/app.EDGE_SCROLL,0.72)
			elif app.mouse.x>app.VIEW.x-app.EDGE_SCROLL:edge.x=pow((app.mouse.x-(app.VIEW.x-app.EDGE_SCROLL))/app.EDGE_SCROLL,0.72)
			if app.mouse.y<app.EDGE_SCROLL:edge.y=-pow((app.EDGE_SCROLL-app.mouse.y)/app.EDGE_SCROLL,0.72)
			elif app.mouse.y>app.VIEW.y-app.EDGE_SCROLL:edge.y=pow((app.mouse.y-(app.VIEW.y-app.EDGE_SCROLL))/app.EDGE_SCROLL,0.72)
			v+=edge
		if v!=Vector2.ZERO and app.modal=="":
			var new_zoom=app.zoom_goal
			app.camera.view(app.focus_goal+v.limit_length()*dt*805.0/new_zoom,new_zoom)
		if app.connected and not app.lan.host:
			var previous=app.world.turn
			app.lan.advance(app.world)
			app.lag_warning=app.lag_warning+dt if previous==app.world.turn else 0.0
		else:
			app.world.session.advance_time(dt,app.lan.advance if app.connected else Callable())
		if app.world.complaints.size()>0:
			problem(app.world.complaints[-1])
			app.world.complaints.clear()
		var target=clampf((fmod(app.world.elapsed,125.0)-85.0)/7.0,0.0,1.0)*clampf((125-fmod(app.world.elapsed,125))/7.0,0.0,1.0)
		app.night_mix=lerpf(app.night_mix,target,dt*3.0)
		if app.world.phase==3 and not app.aim_tracking:
			app.aim_tracking=true
			if app.world.mode!=2:
				app.world.notice("终焉 · 巨兽血量低于 10%，关注命中顺序",1)
				if app.selection.is_empty() and app.placement=="" and not app.flag_mode and not app.pan:app.camera.view(Vector2(0,84),0.57)
		app.audio.track("last_wave" if app.world.phase>=2 else "harbour")
		app.picking.prune_selection()
		app.hints_age+=dt
		if app.world.winner>=0:
			app.screen=Screen.FINISH
			app.modal=""
			app.ui.reset()
			app.placement=""
			app.flag_mode=false
			app.camera.view(Vector2.ZERO,1.13)
			app.pan=false
	elif app.screen==Screen.FINISH:
		app.after+=dt
		app.sea_time+=dt
		app.world.shake=maxf(0.0,app.world.shake-dt)
		if app.after>1.65:
			if app.connected:app.lan.close()
			app.screen=Screen.RESULT
			app.ui.reset()
	var k=1.0-exp(-dt*12.0)
	app.focus=app.focus.lerp(app.focus_goal,k)
	app.lens=lerpf(app.lens,app.zoom_goal,k)
	if absf(app.lens-app.zoom_goal)<0.0007:app.lens=app.zoom_goal
	var nudge=Vector2.ZERO
	if app.world.shake>0.0 and app.modal=="" and app.screen!=Screen.TITLE:
		nudge=Vector2(sin(app.sea_time*80.0),sin(app.sea_time*63.0))*app.world.shake*12
	app.cam.position=(app.focus+nudge).round()
	app.cam.zoom=Vector2.ONE*app.lens
	if app.placement!="":
		var tile=app.build_tile()
		if tile!=app.last_tile or app.placement!=app.last_kind or app.world.turn%10==0:
			app.last_tile=tile
			app.last_kind=app.placement
			app.site_issue=app.world.construction.check_site(app.world.teams[app.world.viewer],app.placement,tile)
	for sound in app.world.sounds:app.audio.fx(sound)
	app.world.sounds.clear()
	if not app.audio.on or not app.audio.music_on:app.audio.track("")
	app.ui.present(app.world.session.read_view(HudInputs.capture(app)))
	if app.ui.hit(app.mouse)!="":Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	elif app.pan:Input.set_default_cursor_shape(Input.CURSOR_DRAG)
	elif app.placement!="" or app.flag_mode:Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	else:Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func problem(txt:String):
	app.error=txt
	app.error_timer=2.5
	app.audio.fx("error")
