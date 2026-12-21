extends "res://game/app/controller.gd"
const Screen=preload("res://game/app/screen_state.gd")
## Menu transitions, panel navigation and button dispatch.
const MatchState=preload("res://game/match.gd")

func dialog(s:String):
	app.modal=s
	app.choosing=false
	app.boxing=false
	app.pan=false
	app.mini_pan=false
	app.error=""
	app.ui.reset()
	app.audio.fx("select")

func close():
	if app.modal in ["lan","lobby"]:
		app.lan.close()
		app.net_error=""
		dialog("")
		return
	if app.modal in ["help","credits","settings","confirm"]:
		var ret=app.pause_back
		app.pause_back=""
		dialog(ret)
	else:dialog("")

func button(code:String):
	if code.is_empty() or code.begins_with("res"):return
	if code in ["worker_auto_toggle","focus_next"]:
		if app.world!=null and app.world.viewer>=0:app.actions.order(code)
		return
	if code=="menu_start":
		app.screen=Screen.MODE_SELECT
		app.modal=""
		app.ui.reset()
		app.audio.fx("select")
		return
	if code=="menu_back":
		app.flow.title()
		return
	if code.begins_with("mode") and code.length()>4:
		app.menu_mode=clampi(int(code.right(1)),0,2)
		app.map_id=0
		app.world=MatchState.new(0,0,app.map_id,app.race_select)
		app.screen=Screen.SETUP
		app.modal=""
		app.camera.view(Vector2.ZERO,0.43,true)
		app.ui.reset()
		app.audio.fx("select")
		return
	if code=="setup_back":
		app.screen=Screen.MODE_SELECT
		app.ui.reset()
		return
	if code=="setup_start":
		app.flow.start(app.menu_mode,0,false,app.race_select)
		return
	if code.begins_with("site"):
		var i=int(code.substr(4))
		if i<app.world.posts.size():app.camera.view(app.world.posts[i].p+app.FOOT,0.65)
		return
	if code.begins_with("race"):
		app.race_select=clampi(int(code.right(1)),0,3)
		if app.screen==Screen.SETUP:
			app.world=MatchState.new(0,0,app.map_id,app.race_select)
			app.ui.reset()
		else:
			app.flow.title()
		return
	if code.begins_with("lan"):
		app.lobby.lan_ui(code)
		return
	if code=="map":
		if app.screen==Screen.BATTLE:
			app.mini_pan=true
			app.camera.view(app.ui.map_point(app.mouse),maxf(0.52,app.zoom_goal),true)
		return
	if code.begins_with("start"):
		app.flow.start(int(code.right(1)))
		return
	if code=="again":
		app.flow.start(app.world.mode)
		return
	if code=="title":
		if app.screen==Screen.BATTLE:
			app.pause_back="pause"
			dialog("confirm")
		else:app.flow.title()
		return
	if code=="leave":
		app.flow.title()
		return
	if code=="exit":
		app.get_tree().quit()
		return
	if code=="close":
		if app.modal=="confirm":app.pause_back=""
		close()
		return
	if code=="pause":
		dialog("pause" if app.modal=="" else "")
		return
	if code in ["help","credits","settings"]:
		app.pause_back=app.modal
		app.help_page=0
		dialog(code)
		return
	if code.begins_with("guide"):
		app.help_page=int(code.right(1))
		return
	if code in ["mute","music","guidance","edge","hints"]:
		if code=="mute":app.audio.toggle()
		if code=="music":app.audio.music_on=not app.audio.music_on
		if code=="guidance":app.show_info=not app.show_info
		if code=="edge":app.edge_scroll=not app.edge_scroll
		if code=="hints":app.tooltips=not app.tooltips
		app.lifecycle.preferences()
		return
	if code=="fullscreen":
		if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if app.modal!="" or app.screen!=Screen.BATTLE:return
	var t=app.world.teams[app.world.viewer]
	match code:
		"home":
			app.camera.view(app.camera.home_view(),app.START_ZOOM,true)
		"lord":
			app.picking.choose([t.lord],false,false)
			app.camera.view(t.lord.p-Vector2(0,-40),1.04)
		"center":app.camera.view(Vector2(0,86),0.56 if app.world.meadow else 0.90)
		"less","more":
			app.actions.order("party",-1 if code=="less" else 1)
			app.audio.fx("select")
		"cancel":app.actions.cancel()
		"deselect":app.picking.clear_selection()
		"troops":app.picking.choose(app.world.combat.troops_of(t),false,false)
		"halt":app.actions.squad("hold")
		"to_boss":app.actions.squad("boss")
		"muster":app.flag_mode=true
		"focus_group":app.picking.focus_selected()
		"context":app.context_ui=true
		"next_post":app.picking.focus_post()
		"named":app.show_names=not app.show_names
		_:
			if code.begins_with("tab"):
				app.actions.cancel()
				app.context_ui=false
				app.command_expanded=true
				app.current_tab=int(code.right(1))
				app.audio.fx("select")
			elif code.begins_with("stance"):app.actions.squad("stance",int(code.right(1)))
			elif code.begins_with("portrait"):
				var id=int(code.substr(8))
				var v=app.world.lookup.get(id)
				if v!=null:app.picking.choose([v],Input.is_key_pressed(KEY_SHIFT),true)
			elif code.begins_with("group"):app.picking.group(int(code.right(1)),false)
			elif code.begins_with("team"):
				var id=int(code.right(1))
				app.camera.view(app.world.bases[id]+Vector2(0,51),app.START_ZOOM)
			else:app.actions.act(code)
