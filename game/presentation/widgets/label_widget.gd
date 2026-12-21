extends RefCounted
const Paint=preload("res://game/presentation/theme/palette.gd")

static func label(hud,s:String,p:Vector2,size:=16,col:=Paint.FOAM,align:=0,outline:=0,line_col:=Paint.INK,max_w:float=-1.0):
	# Use a baseline so UI remains stable when numbers change.
	if s.is_empty():return
	var width=Paint.TXT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var start=p.round()
	if align==1:start.x-=roundf(width*0.5)
	elif align==2:start.x-=width
	if hud.measure_layout:
		var area=Rect2(start-Vector2(0,Paint.TXT.get_ascent(size)),Vector2(width,Paint.TXT.get_height(size)))
		hud.text_boxes.append([s,area.grow(outline)])
	if outline>0:hud.draw_string_outline(Paint.TXT,start,s,HORIZONTAL_ALIGNMENT_LEFT,max_w,size,outline,line_col)
	hud.draw_string(Paint.TXT,start,s,HORIZONTAL_ALIGNMENT_LEFT,max_w,size,col)
