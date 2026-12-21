@tool
extends "res://game/paint.gd"
## Grass, rock and water tiles come from the same atlas as the original islands.
const Valley=preload("res://game/domain/world/terrain_map.gd")
var map
var textures
var banks=[]
var terrain_ready=false
var blades
var fog:ColorRect

func bind(controller,veil:ColorRect):
	app=controller
	fog=veil
	visible=controller.world.meadow
	fog.visible=false
	if not visible:return
	if terrain_ready and map==controller.world.field:return
	map=controller.world.field
	textures=preload("res://game/presentation/world_view/map_textures.gd").new(map)
	banks.clear()
	var lanes=Image.create(128,128,false,Image.FORMAT_L8)
	lanes.fill(Color.BLACK)
	for c in map.roads:
		lanes.set_pixel(c.x+64,c.y+64,Color.WHITE)
	for c in map.water:
		if c in map.bridges:continue
		for d in Valley.DIRS:
			if not map.water.has(c+d):
				banks.append(Valley.center(c+d))
				break
	blades=ShaderMaterial.new()
	blades.shader=preload("res://game/grass.gdshader")
	blades.set_shader_parameter("lanes",ImageTexture.create_from_image(lanes))
	$Land.material=blades
	if not terrain_ready:
		terrain_ready=true
		$Land.draw.connect(_terrain)
		$Relief.draw.connect(_relief)
		$Tracks.draw.connect(_details)
	$Land.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	$Relief.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	$Tracks.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	for layer in get_children():layer.queue_redraw()
	fog.material=ShaderMaterial.new()
	fog.material.shader=preload("res://game/fog.gdshader")
	fog.material.set_shader_parameter("sight",textures.fog_texture())

func _process(dt):
	if Engine.is_editor_hint() or not visible or not app or not map:return
	time=app.sea_time
	if fog:
		fog.visible=app.screen in ["battle","finish"] and not map.fog.no_fog
		if fog.visible:
			fog.material.set_shader_parameter("sight",textures.fog_texture())
			fog.material.set_shader_parameter("night",app.night_mix)
			fog.material.set_shader_parameter("overview",clampf((0.21-app.lens)/0.13,0,1))
	queue_redraw()

func _draw():
	if not map or not app:return
	var view=app.viewbox(140)
	if app.lens<0.18:return
	var i=0
	for p in banks:
		i+=1
		if not view.has_point(p):continue
		anim("world/water_foam",p+Vector2(0,7),Vector2(192,192),int(time*8)+i,1.15)
	for j in 46:
		var phi=j*2.4
		var p=Vector2(cos(phi)*451,sin(phi)*389)
		if not view.has_point(p) or j%4!=0:continue
		anim("world/water_rocks_0"+str(1+j%3),p,Vector2(64,64),int(time*7)+j,0.75)

func _terrain():
	if not map:return
	var img=tex("world/tilemap_color1")
	var land=$Land
	for y in range(-64,64):
		for x in range(-64,64):
			var c=Vector2i(x,y)
			if map.water.has(c):continue
			var p=Vector2(c*64)
			var l=map.water.has(c+Vector2i.LEFT)
			var r=map.water.has(c+Vector2i.RIGHT)
			var u=map.water.has(c+Vector2i.UP)
			var d=map.water.has(c+Vector2i.DOWN)
			var col=3 if l and r else (0 if l else (2 if r else 1))
			var row=3 if u and d else (0 if u else (2 if d else 1))
			if d:land.draw_texture_rect_region(img,Rect2(p+Vector2(0,16),Vector2(64,64)),Rect2((col+5)*64,320,64,64),Color("84b6be"))
			land.draw_texture_rect_region(img,Rect2(p,Vector2(64,64)),Rect2(col*64,row*64,64,64))

func _relief():
	if not map:return
	var cliff=tex("world/tilemap_color1")
	var rise=$Relief
	for c in map.cliffs:
		var p=Vector2(c*64)
		var left=not map.cliffs.has(c+Vector2i.LEFT)
		var right=not map.cliffs.has(c+Vector2i.RIGHT)
		var up=not map.cliffs.has(c+Vector2i.UP)
		var down=not map.cliffs.has(c+Vector2i.DOWN)
		var col=3 if left and right else (0 if left else (2 if right else 1))
		var row=3 if up and down else (0 if up else (2 if down else 1))
		if down:
			rise.draw_texture_rect_region(cliff,Rect2(p+Vector2(0,22),Vector2(64,64)),Rect2((5+col)*64,320,64,64),Color("e4f3fa"))
		rise.draw_texture_rect_region(cliff,Rect2(p-Vector2(0,42),Vector2(64,64)),Rect2((5+col)*64,row*64,64,64))
	for c in map.bridges:
		var horizontal=map.bridges[c]==1
		var p=Vector2(c*64)
		rise.draw_rect(Rect2(p,Vector2(64,64)),Color("623938"))
		for i in 4:
			var v=p+(Vector2(i*16,0) if horizontal else Vector2(0,i*16))
			var plank=Vector2(14,64) if horizontal else Vector2(64,14)
			var line=Vector2(2,64) if horizontal else Vector2(64,2)
			rise.draw_rect(Rect2(v,plank),Color("b3764b") if i%2 else Color("c78554"))
			rise.draw_rect(Rect2(v,line),Color("e6ad67"))
		for s in [-1,1]:
			var border=Vector2i(0,s) if horizontal else Vector2i(s,0)
			if map.bridges.has(c+border):continue
			var bit=Vector2(0,1) if horizontal else Vector2(1,0)
			var rail=p+bit*(58 if s==1 else 1)
			var size=Vector2(64,7) if horizontal else Vector2(7,64)
			rise.draw_rect(Rect2(rail-Vector2(0,13),size),Color("6a3d32"))
			rise.draw_rect(Rect2(rail-Vector2(0,16),size*Vector2(1,0.52)),Color("e9ad6a"))
			rise.draw_rect(Rect2(rail-Vector2(6,25),Vector2(14,32)),Color("643935"))
			rise.draw_rect(Rect2(rail-Vector2(4,23),Vector2(7,28)),Color("ac6544"))
			rise.draw_circle(rail-Vector2(0,24),8,Color("754232"))
			rise.draw_circle(rail-Vector2(0,24),6,Color("efba7b"))

func _details():
	if not map:return
	var ground=$Tracks
	var rng=RandomNumberGenerator.new()
	rng.seed=map.map_seed^1839
	for item in map.decor:
		var p=item[0]
		var kind=item[1]
		if kind<5:
			for j in rng.randi_range(3,10):
				var d=Vector2(rng.randi_range(-24,24),rng.randi_range(-20,20))
				ground.draw_rect(Rect2(p+d,Vector2(4,9)),Color("679245"))
				ground.draw_rect(Rect2(p+d-Vector2(2,0),Vector2(7,4)),[Color("fff9bf"),Color("ffe77d"),Color("f7e6de")][j%3])
				ground.draw_rect(Rect2(p+d,Vector2(3,3)),Color("e6954c"))
		elif kind<8:
			var size=20+rng.randi_range(0,23)
			ground.draw_texture_rect(tex("world/rock"+str(rng.randi_range(1,4))),Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),false)
		else:
			ground.draw_texture_rect_region(tex("world/bushe"+str(rng.randi_range(1,4))),Rect2(p-Vector2(42,51),Vector2(84,84)),Rect2(0,0,128,128))
	# The broken rock line and small clusters on the ridges reuse island scenery.
	var woods=map.trees.duplicate()
	for c in map.cliffs:
		if not map.cliffs.has(c+Vector2i.UP):continue
		var p=Valley.center(c)+Vector2(rng.randi_range(-10,10),-36+rng.randi_range(-8,8))
		var kind=rng.randf()
		if kind<0.17 and map.cliffs.has(c+Vector2i.LEFT):
			woods.append({"p":p,"style":rng.randi_range(1,4)})
		elif kind<0.29:
			ground.draw_texture_rect_region(tex("world/bushe"+str(rng.randi_range(1,4))),Rect2(p-Vector2(47,61),Vector2(94,94)),Rect2(0,0,128,128))
		elif kind<0.44:
			var size=rng.randi_range(25,50)
			ground.draw_texture_rect(tex("world/rock"+str(rng.randi_range(1,4))),Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),false)
	woods.sort_custom(func(a,b):return a.p.y<b.p.y)
	for q in woods:
		var tall=q.style<=2
		var size=Vector2(192,256 if tall else 192)
		var sz=size*(0.83 if tall else 0.89)
		var img=tex("world/tree"+str(q.style))
		ground.draw_texture_rect_region(img,Rect2(q.p-sz*Vector2(0.5,0.88),sz),Rect2(Vector2.ZERO,size))
