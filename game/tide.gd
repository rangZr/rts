@tool
extends "res://game/paint.gd"
## Animated shoreline details for the land map's lake and river tiles.
var ocean:ColorRect
var rocks:Array=[]

func _ready():
	super._ready()
	ocean=$SeaSurface
	var rng=RandomNumberGenerator.new()
	rng.seed=291
	for i in 235:
		var v=Vector2(rng.randf_range(-1930,1930),rng.randf_range(-1240,1240))
		if v.length()<250:continue
		var gap=v.abs()-Vector2(864,512)
		gap=gap.abs()-Vector2(540,338)
		if gap.x<100 and gap.y<60:continue
		if gap.length()>320 and i%3!=0:continue
		rocks.append([v,rng.randi_range(1,4),rng.randf_range(0.42,0.98)])

func _process(_dt):
	if not Engine.is_editor_hint():refresh()

func refresh():
	if not app or not ocean:return
	time=app.sea_time
	if not Engine.is_editor_hint():
		ocean.material.set_shader_parameter("seconds",time)
		ocean.material.set_shader_parameter("danger",minf(1.0,app.world.phase/2.7))
	queue_redraw()

func _draw():
	if not app or app.world.meadow:return
	var view=app.viewbox(160.0)
	for i in rocks.size():
		var r=rocks[i]
		if view.has_point(r[0]):
			anim("world/water_rocks_0"+str(r[1]),r[0],Vector2(64,64),i+int(time*8),r[2])
