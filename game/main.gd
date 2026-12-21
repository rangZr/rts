extends Node2D
## Scene composition. Rules, input, navigation and rendering live in their owning modules.
const Room = preload("res://game/infrastructure/net/lan_session.gd")
var lan=Room.new()
var connected=false
var ip_input=""
var addresses=[]
var address_index=0
var net_error=""
var lag_warning=0.0

const MAP_FIT=0.246
var map_id:=0
var race_select:=0
var selection=[]
var groups={}
var choosing=false
var boxing=false
var box_from=Vector2.ZERO
var add_pick=false
var group_time=-1000
var group_key=-1
var context_ui=false
var command_expanded=false
var edge_scroll=true
const EDGE_SCROLL=24.0
var last_order=""
var hints_age=0.0
const START_ZOOM=0.585
const VIEW=Vector2(1280,720)
const FOOT=Vector2(0,36)
var world
var ui
var audio
var cam:Camera2D
const Screen=preload("res://game/app/screen_state.gd")
var screen=Screen.TITLE
var modal=""
var menu_mode:=0
var mouse:=Vector2(-100,-100)
var placement=""
var site_issue=""
var flag_mode=false
var selected=null
var current_tab=1
var show_names=false
var show_info=true
var lens:=0.60
var zoom_goal:=0.60
var focus:=Vector2.ZERO
var focus_goal:=Vector2.ZERO
var pan=false
var mini_pan=false
var sea_time=0.0
var night_mix:=0.0
var after:=0.0
var error=""
var error_timer=0.0
var last_tile=Vector2i(100,100)
var last_kind=""
var aim_tracking=false
var drag_start=Vector2.ZERO
var press_action=""
var stats=[false,false,false,false]
var pause_back=""
var help_page=0
var auto_check=false
var tooltips=true

var camera=preload("res://game/app/camera_controller.gd").new(self)
var picking=preload("res://game/app/selection_controller.gd").new(self)
var lobby=preload("res://game/app/lobby_controller.gd").new(self)
var controls=preload("res://game/app/input_controller.gd").new(self)
var actions=preload("res://game/app/battle_interaction.gd").new(self)
var menu=preload("res://game/app/menu_controller.gd").new(self)
var flow=preload("res://game/app/game_flow.gd").new(self)
var lifecycle=preload("res://game/app/app_root.gd").new(self)
var deck=preload("res://game/app/command_deck.gd").new(self)

func _ready():
	lifecycle.ready()

func start(variant:int,seed_num:=0,networked:=false,race_no:=-1):
	flow.start(variant,seed_num,networked,race_no)

func title():
	flow.title()

func mouse_world()->Vector2:
	return camera.mouse_world()

func viewbox(extra:float)->Rect2:
	return camera.viewbox(extra)

func build_tile()->Vector2i:
	return actions.build_tile()

func _process(dt):
	flow.process(dt)

func cancel():
	actions.cancel()

func _button(code:String):
	menu.button(code)

func _act(k:String):
	actions.act(k)

func _choose(units:Array,add:bool,toggle:bool):
	picking.choose(units,add,toggle)

func _squad(op:String,x:int=0,y:int=0)->String:
	return actions.squad(op,x,y)

func _input(event:InputEvent):
	controls.input(event)

func card(section:int,i:int)->String:
	return deck.card(section,i)

func card_count(section:int)->int:
	return deck.card_count(section)

func home_view()->Vector2:
	return camera.home_view()

func _exit_tree():
	lifecycle.exit_tree()
