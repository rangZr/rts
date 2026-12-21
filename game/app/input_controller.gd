extends "res://game/app/controller.gd"
const Screen=preload("res://game/app/screen_state.gd")
## Translate pointer events and hotkeys to scene actions.

func input(event:InputEvent):
	if app.ui==null:return
	if event is InputEventMouse:
		app.mouse=event.position
		if event is InputEventMouseMotion:
			if app.pan:app.camera.view(app.focus_goal-event.relative/app.lens,app.lens,true)
			if app.mini_pan:app.camera.view(app.ui.map_point(app.mouse),maxf(0.52,app.zoom_goal),true)
			if app.choosing and app.mouse.distance_to(app.drag_start)>=6:app.boxing=true
			return
		if not event is InputEventMouseButton:return
		var code:String=app.ui.hit(app.mouse)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				app.drag_start=app.mouse
				app.press_action=code
				app.add_pick=event.shift_pressed
				if code=="map":app.menu.button(code)
				if app.screen==Screen.BATTLE and app.modal=="" and not app.ui.blocked(app.mouse) and app.placement=="" and not app.flag_mode:
					app.choosing=true
					app.box_from=app.mouse_world()
			else:
				app.mini_pan=false
				if app.choosing and (app.boxing or app.mouse.distance_to(app.drag_start)>=6):
					app.picking.box_select()
				elif code!="map" and app.press_action==code and app.mouse.distance_to(app.drag_start)<14:
					if code!="":app.menu.button(code)
					elif app.screen==Screen.BATTLE and app.modal=="" and not app.ui.blocked(app.mouse):app.actions.click_world()
				app.choosing=false
				app.boxing=false
				app.press_action=""
			return
		if not event.pressed:
			if event.button_index==MOUSE_BUTTON_MIDDLE:app.pan=false
			return
		if app.modal!="":
			if event.button_index==MOUSE_BUTTON_RIGHT:app.menu.close()
			return
		if app.screen!=Screen.BATTLE:return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:app.camera.zoom(1.16)
			MOUSE_BUTTON_WHEEL_DOWN:app.camera.zoom(1.0/1.16)
			MOUSE_BUTTON_MIDDLE:app.pan=true
			MOUSE_BUTTON_RIGHT:
				if app.placement!="" or app.flag_mode:app.actions.cancel()
				elif code=="map":app.actions.context(app.ui.map_point(app.mouse),true)
				elif code=="next_post" and app.world.meadow:
					var site=app.picking.closest_objective()
					if site!=null:app.actions.context(site.p,true)
					else:app.flow.problem("已控制所有据点")
				elif code.begins_with("site") and app.world.meadow:app.actions.context(app.world.posts[int(code.substr(4))].p,true)
				elif not app.ui.blocked(app.mouse):app.actions.context(app.mouse_world())
		return
	if not event is InputEventKey or not event.pressed or event.echo:return
	var key=event.keycode
	if key==KEY_F11:
		app.menu.button("fullscreen")
		return
	if key==KEY_M:
		app.menu.button("mute")
		return
	if key==KEY_ESCAPE:
		if app.modal!="":app.menu.close()
		elif app.placement!="" or app.flag_mode:app.actions.cancel()
		elif app.selected!=null:app.picking.clear_selection()
		elif app.screen==Screen.BATTLE:app.menu.dialog("pause")
		elif app.screen==Screen.RESULT:app.flow.title()
		return
	if app.modal!="":
		if app.modal=="lan" and app.lan.status=="offline":app.lobby.type_ip(event)
		elif key==KEY_P and app.modal=="pause":app.menu.close()
		elif key==KEY_F1 and app.modal=="help":app.menu.close()
		return
	if key==KEY_F1:
		app.menu.button("help")
		return
	if app.screen==Screen.TITLE:
		if key in [KEY_ENTER,KEY_KP_ENTER]:app.menu.button("menu_start")
		elif key==KEY_J:app.menu.button("lan")
		return
	if app.screen==Screen.MODE_SELECT:
		if key==KEY_ESCAPE:app.menu.button("menu_back")
		elif key in [KEY_1,KEY_2,KEY_3]:app.menu.button("mode"+str(key-KEY_1))
		return
	if app.screen==Screen.SETUP:
		if key==KEY_ESCAPE:app.menu.button("setup_back")
		elif key in [KEY_ENTER,KEY_KP_ENTER]:app.menu.button("setup_start")
		elif key>=KEY_1 and key<=KEY_4:app.menu.button("race"+str(key-KEY_1))
		return
	if app.screen==Screen.RESULT and key==KEY_ENTER:
		app.menu.button("again")
		return
	if app.screen!=Screen.BATTLE:return
	if key>=KEY_0 and key<=KEY_9:
		if event.alt_pressed and key>=KEY_1 and key<=KEY_8:app.actions.act(app.deck.card(app.current_tab,key-KEY_1))
		else:app.picking.group(key-KEY_0,event.ctrl_pressed)
	elif key>=KEY_F2 and key<=KEY_F5:app.menu.button("tab"+str(key-KEY_F2))
	else:
		match key:
			KEY_SPACE,KEY_HOME:app.menu.button("home")
			KEY_P:app.menu.button("pause")
			KEY_B:app.menu.button("tab0")
			KEY_T:app.menu.button("tab1")
			KEY_G:app.menu.button("tab2")
			KEY_C:app.menu.button("center")
			KEY_Q:app.actions.act("thunder")
			KEY_R:app.actions.act("meteor")
			KEY_X:app.actions.act("verdict")
			KEY_K:app.menu.button("tab3")
			KEY_L:app.menu.button("tab4")
			KEY_N:app.menu.button("named")
