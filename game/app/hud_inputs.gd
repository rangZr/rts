extends RefCounted
const Screen=preload("res://game/app/screen_state.gd")
## Copy window state and identifiers. Never pass a scene, entity, or command callback.
static func capture(app) -> Dictionary:
	var ui={
		"address_index":app.address_index,
		"addresses":app.addresses,
		"after":app.after,
		"box_from":app.box_from,
		"boxing":app.boxing,
		"command_expanded":app.command_expanded,
		"connected":app.connected,
		"context_ui":app.context_ui,
		"current_tab":app.current_tab,
		"edge_scroll":app.edge_scroll,
		"error":app.error,
		"flag_mode":app.flag_mode,
		"focus":app.focus,
		"groups":app.groups,
		"help_page":app.help_page,
		"hints_age":app.hints_age,
		"ip_input":app.ip_input,
		"lag_warning":app.lag_warning,
		"last_order":app.last_order,
		"lens":app.lens,
		"modal":app.modal,
		"mouse":app.mouse,
		"net_error":app.net_error,
		"night_mix":app.night_mix,
		"placement":app.placement,
		"race_select":app.race_select,
		"screen":app.screen,
		"sea_time":app.sea_time,
		"selection":app.selection,
		"show_info":app.show_info,
		"site_issue":app.site_issue,
		"stats":app.stats,
		"tooltips":app.tooltips,
		"zoom_goal":app.zoom_goal
	}
	if app.screen==Screen.BATTLE and app.world.meadow:
		ui.map_image=app.get_node("Archipelago/Meadow").textures.map_texture()
	ui.fullscreen=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	ui.audio={"on":app.audio.on,"music_on":app.audio.music_on}
	var room=app.lan
	ui.lan={"host":room.host,"ip":room.ip,"map_id":room.map_id,"mask":room.mask,
		"mode_selected":room.mode_selected,"slot":room.slot,"status":room.status}
	ui.selected_id=app.selected.id if app.selected!=null else 0
	ui.cards=[]
	ui.card_labels=[]
	if app.placement=="bolt":ui.build_tile=app.build_tile()
	if app.command_expanded:
		var visible=app.deck.cards(app.current_tab)
		for i in visible.size():
			var id=visible[i]
			ui.cards.append(id)
			ui.card_labels.append(app.deck.card_label(app.current_tab,i,id))
	return ui
