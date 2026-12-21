@tool
extends RefCounted
## A texture cache belongs to a single bound map and is discarded on rebind.
var map
var mini:ImageTexture
var shroud:ImageTexture

func _init(terrain):
	map=terrain

func map_texture():
	if mini!=null:return mini
	var im=Image.create(128,128,false,Image.FORMAT_RGB8)
	for x in range(-64,64):
		for y in range(-64,64):
			var c=Vector2i(x,y)
			var color=Color("90b85d") if map.soil[c]==1 else Color("7ea955")
			if map.water.has(c):color=Color("2d92ae")
			if map.forest.has(c):color=Color("29624b")
			if map.cliffs.has(c):color=Color("788870")
			if map.roads.has(c) and not map.water.has(c):color=Color("cfb475")
			if map.bridges.has(c):color=Color("bc824d")
			im.set_pixel(x+64,y+64,color)
	mini=ImageTexture.create_from_image(im)
	return mini

var uploaded=-100
func fog_texture():
	if uploaded==map.fog.explored_frame and shroud!=null:return shroud
	var pixels=map.fog.seen.duplicate()
	for i in 16384:
		if map.fog.current[i]!=0:pixels[i]=255
	var image=Image.create_from_data(128,128,false,Image.FORMAT_L8,pixels)
	if shroud==null:shroud=ImageTexture.create_from_image(image)
	else:shroud.update(image)
	uploaded=map.fog.explored_frame
	return shroud
