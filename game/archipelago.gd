@tool
extends Node2D
## Live map preview in the Godot 2D workspace. No gameplay, audio or network
## services run while the level is being edited.
const Simulation=preload("res://game/match.gd")
@export_group("编辑器预览")
@export_enum("开局","终焉") var preview_stage:=0:
	set(v):
		preview_stage=v
		if is_node_ready() and Engine.is_editor_hint():refresh()
@export_range(0.0,15.0,0.1) var preview_time:=3.1:
	set(v):
		preview_time=v
		if is_node_ready() and Engine.is_editor_hint():refresh()
@export_group("单人对局")
## Godot F5 / F6 调试时可直接进入战局。发行版本固定从主菜单启动。
@export_enum("主菜单","领主速战","长战","终焉练习") var launch_mode:=0
@export_group("翠绿王境 · 单人")
@export_range(1000,50000,100) var grass_quick_health:=18500
@export_range(10000,200000,100) var grass_long_health:=111000
@export_group("初始资源 · 单人")
@export var opening_resources:=Vector4i(48,55,25,40)
var world
var sea_time=0.0
var lens=0.65
var selected=null
var selection=[]
var night_mix=0.0
var after=0.0
var screen="title"
var placement=""
var flag_mode=false
var show_names=false

func _ready():
	if Engine.is_editor_hint():refresh()
	else:
		position=Vector2.ZERO
		scale=Vector2.ONE

func configure(game):
	if game.mode!=2:
		game.full=grass_quick_health if game.mode==0 else grass_long_health
		game.boss=game.full
		game.opening_hp=game.boss
		for t in game.teams:
			for i in 4:t.res[i]=maxi(0,opening_resources[i])

func connect_layers(controller):
	var meadow=true
	$Meadow.bind(controller,$FogOfWar)
	var surface=$Tide/SeaSurface
	var size=Vector2(10000,10000)
	surface.size=size
	surface.position=-size/2
	surface.material.set_shader_parameter("size_px",size)
	surface.material.set_shader_parameter("meadow",meadow)
	$Tide.app=controller
	# The only playable map is the land valley. Tide remains solely as the
	# shared lake/river surface renderer.
	for layer in $Layers.get_children():
		layer.app=controller
		layer.game=controller.world

func refresh():
	if not Engine.is_editor_hint() or not has_node("Tide") or not has_node("Layers"):return
	sea_time=preview_time
	scale=Vector2.ONE*0.083
	world=Simulation.new(0 if preview_stage==0 else 2,3412,0)
	if world.meadow:world.field.fog.no_fog=true
	connect_layers(self)
	$Tide.refresh()
	for layer in $Layers.get_children():layer.refresh()

func viewbox(extra:float)->Rect2:
	return Rect2(-4500,-4500,9000,9000).grow(extra)
