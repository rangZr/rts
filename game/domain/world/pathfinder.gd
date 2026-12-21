@tool
extends "res://game/domain/world/map_grid.gd"
var grid=AStarGrid2D.new()

func _init():
	grid.region=REGION
	grid.cell_size=Vector2(64,64)
	grid.offset=Vector2(32,32)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()

func configure_cell(cell:Vector2i,blocked:bool,road:bool):
	if blocked:grid.set_point_solid(cell)
	else:grid.set_point_weight_scale(cell,1.0 if road else 1.08)

func find(from:Vector2i,to:Vector2i)->PackedVector2Array:
	return grid.get_point_path(from,to)

func open_tile(c:Vector2i)->bool:
	return REGION.has_point(c) and not grid.is_point_solid(c)

func set_solid(c:Vector2i,value:bool):
	if REGION.has_point(c):grid.set_point_solid(c,value)

func seal_pockets(start:Vector2, plant_tree:Callable):
	var from=tile(start)
	var queue:Array[Vector2i]=[from]
	var reached={from:true}
	var index=0
	while index<queue.size():
		var cur=queue[index]
		index+=1
		for d in DIRS:
			var next=cur+d
			if not reached.has(next) and open_tile(next):
				reached[next]=true
				queue.append(next)
	for x in range(-64,64):
		for y in range(-64,64):
			var q=Vector2i(x,y)
			if not reached.has(q) and open_tile(q):
				grid.set_point_solid(q)
				if absi(x)<61 and absi(y)<61:plant_tree.call(q)
