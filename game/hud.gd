extends "res://game/paint.gd"
const Zh=preload("res://game/content/text/zh_cn.gd")
const MenuScreen=preload("res://game/presentation/screens/menu_screen.gd")
const DialogScreen=preload("res://game/presentation/screens/dialog_screen.gd")
const ResultsScreen=preload("res://game/presentation/screens/results_screen.gd")
const StatusPanel=preload("res://game/presentation/hud/status_panel.gd")
const Minimap=preload("res://game/presentation/hud/minimap.gd")
const CardPanel=preload("res://game/presentation/hud/card_panel.gd")
const CommandPanel=preload("res://game/presentation/hud/command_panel.gd")
const BuildingPanel=preload("res://game/presentation/hud/building_panel.gd")
const ProductionPanel=preload("res://game/presentation/hud/production_panel.gd")
const UnitPanel=preload("res://game/presentation/hud/unit_panel.gd")
const HeroPanel=preload("res://game/presentation/hud/hero_panel.gd")
const HudButton=preload("res://game/presentation/widgets/button.gd")
const ReadModel=preload("res://game/application/battle_read_model.gd")
const Content=preload("res://game/content/catalog.gd")
const AVATAR=["ui/av1","ui/av2","ui/av3","ui/av4"]
var buttons=[]
var opaque=[]
var game: ReadModel
var home
var hover=""
var prev=""
var hover_age=0.0
var buttons_locked=false

func present(frame: ReadModel):
	game=frame
	app=frame.ui
	home=game.teams[game.viewer]
	queue_redraw()

func reset():
	buttons.clear()
	opaque.clear()
	hover=""
	prev=""
	hover_age=0.0

func _process(dt):
	if not app:return
	time=app.sea_time
	hover=hit(app.mouse)
	if hover!=prev:
		hover_age=0.0
		prev=hover
	hover_age+=dt

func hit(pos:Vector2)->String:
	for i in range(buttons.size()-1,-1,-1):
		if buttons[i][0].has_point(pos):return buttons[i][1]
	return ""

func blocked(p:Vector2)->bool:
	if app.modal!="" or app.screen!="battle":return true
	if hit(p)!="":return true
	for r in opaque:
		if r.has_point(p):return true
	return false

func map_point(p:Vector2)->Vector2:
	var rect=_map_box()
	return ((p-rect.get_center())/rect.size).clamp(Vector2(-0.5,-0.5),Vector2(0.5,0.5))*_map_scale()

func _add(r:Rect2,k:String)->bool:
	if buttons_locked:return false
	buttons.append([r,k])
	return r.has_point(app.mouse)

func _block(r:Rect2):
	opaque.append(r)

func _btn(r:Rect2,k:String,txt:String,chosen=false,sz=16):
	HudButton.btn(self,r,k,txt,chosen,sz)

func _draw():
	text_boxes.clear()
	bar_boxes.clear()
	if not app:return
	buttons.clear()
	opaque.clear()
	buttons_locked=app.modal!=""
	if app.screen=="title":_title()
	elif app.screen=="mode_select":_mode_select()
	elif app.screen=="setup":_setup()
	else:
		if app.night_mix>0.0:box(0,0,1280,720,Color(0.09,0.08,0.34,0.38*app.night_mix))
		if app.screen=="battle":
			_world_ui()
			_top()
			_corner()
			_bottom()
			_hints()
			_messages()
			_focus_info()
			if app.modal=="":_tooltip()
		elif app.screen=="result":_results()
		elif app.screen=="finish":
			draw_rect(Rect2(0,0,1280,720),Color(1,0.89,0.62,maxf(0.0,0.38-app.after)))
			banner_text(Zh.LAST_HIT,Vector2(640,160),48)
			label(R.LORDS[game.winner]+"  ·  "+R.NAME[game.lethal],Vector2(640,565),30,R.TINT[game.winner],1,5)
	if app.modal!="":
		buttons_locked=false
		_dialog()
	if app.error!="":
		var wid=maxf(215,TXT.get_string_size(app.error,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+42)
		cutbox(Rect2(640-wid/2,508,wid,38),Color("36212cf4"),4)
		label(app.error,Vector2(640,533),18,DANGER,1,1)

func _title():
	MenuScreen.title(self)

func sixty()->int:
	return MenuScreen.sixty(self)

func _mode_select():
	MenuScreen.mode_select(self)

func _setup():
	MenuScreen.setup(self)

func _race_feature_panel():
	MenuScreen.race_feature_panel(self)

func _draw_menu_backdrop(title_text:String):
	MenuScreen.draw_menu_backdrop(self,title_text)

func _top():
	StatusPanel.top(self)

func _corner():
	StatusPanel.corner(self)

func _map_scale()->Vector2:
	return Minimap.map_scale(self)

func _map_box()->Rect2:
	return Minimap.map_box(self)

func _map_pos(p:Vector2)->Vector2:
	return Minimap.map_pos(self,p)

func _minimap():
	Minimap.minimap(self)

func _world_ui():
	Minimap.world_ui(self)

func _artwork(k:String,p:Vector2,tint:Color):
	CardPanel.artwork(self,k,p,tint)


func _card(k:String,r:Rect2,key:String,action:bool,title:String=""):
	CardPanel.card(self,k,r,key,action,title)

func _bottom():
	CommandPanel.bottom(self)

func _building_info_right():
	BuildingPanel.building_info_right(self)

func _production_selection(building_kind:String):
	ProductionPanel.production_selection(self,building_kind)

func _selection():
	UnitPanel.selection(self)

func _hero_panel(o:Dictionary,t:Dictionary):
	HeroPanel.hero_panel(self,o,t)


func _hints():
	StatusPanel.hints(self)

func _messages():
	StatusPanel.messages(self)

func _focus_info():
	StatusPanel.focus_info(self)

func _tooltip():
	CardPanel.tooltip(self)


func _dialog():
	DialogScreen.dialog(self)

func _results():
	ResultsScreen.results(self)

func _lan_dialog(m:String):
	DialogScreen.lan_dialog(self,m)

# Forecast includes only attacks already in flight. The rows at the top of the
# The screen also includes interruptible spell charges so the final hit remains readable.

func _chart():
	ResultsScreen.chart(self)
