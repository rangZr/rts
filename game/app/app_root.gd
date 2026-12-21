extends "res://game/app/controller.gd"
## Bind scene services at startup and close the room when the scene is removed.
const MatchState=preload("res://game/match.gd")
const Preferences=preload("res://game/infrastructure/storage/preferences.gd")
const HudInputs=preload("res://game/app/hud_inputs.gd")

func ready():
	app.map_id=0
	app.world=MatchState.new(0,0,app.map_id,app.race_select)
	app.lens=0.43 if app.map_id==0 else 0.60
	app.zoom_goal=app.lens
	app.audio=app.get_node("Audio")
	app.cam=app.get_node("StrategyCamera")
	app.cam.make_current()
	app.cam.position=app.focus
	app.cam.zoom=Vector2.ONE*app.lens
	app.get_node("Archipelago").connect_layers(app)
	app.ui=app.get_node("Interface/HUD")
	app.ui.present(app.world.session.read_view(HudInputs.capture(app)))
	if not OS.get_cmdline_args().has("--embed-parent-window"):
		DisplayServer.window_set_min_size(Vector2i(960,540))
	app.audio.track("harbour")
	load_prefs()
	app.mouse=app.get_viewport().get_mouse_position()
	if not app.auto_check and OS.has_feature("editor") and app.get_node("Archipelago").launch_mode>0:
		app.flow.start(app.get_node("Archipelago").launch_mode-1)

func exit_tree():
	app.lan.close()

func load_prefs():
	if app.auto_check:return
	var saved=Preferences.load_options()
	if saved.is_empty():return
	app.audio.on=saved.on
	app.audio.music_on=saved.music_on
	app.edge_scroll=saved.edge_scroll
	app.show_info=saved.show_info
	app.tooltips=saved.tooltips

func preferences():
	if app.auto_check:return
	Preferences.save_options({"on":app.audio.on,"music_on":app.audio.music_on,
		"edge_scroll":app.edge_scroll,"show_info":app.show_info,"tooltips":app.tooltips})
