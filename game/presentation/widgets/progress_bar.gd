extends RefCounted
const Paint=preload("res://game/presentation/theme/palette.gd")

static func gauge(hud,r:Rect2,f:float,col:Color,bg:=Paint.EDGE):
	if hud.measure_layout:hud.bar_boxes.append(r)
	hud.cutbox(r,bg,2)
	var length=roundf((r.size.x-4)*clampf(f,0.0,1.0))
	if length>0:
		hud.box(r.position.x+2,r.position.y+2,length,r.size.y-4,col.darkened(0.27))
		hud.box(r.position.x+2,r.position.y+2,length,r.size.y-6,col)
		hud.box(r.position.x+2,r.position.y+2,length,2,col.lightened(0.30))
