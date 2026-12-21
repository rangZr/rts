extends RefCounted
const Paint=preload("res://game/presentation/theme/palette.gd")

static func btn(hud,r:Rect2,k:String,txt:String,chosen=false,sz=16):
	var hot=hud._add(r,k)
	while sz>8 and Paint.TXT.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>r.size.x-8:sz-=1
	var down=hot and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var place=r
	if down:place.position.y+=2
	var gold=chosen
	hud.cutbox(Rect2(place.position+Vector2(0,2),r.size),Paint.EDGE,4)
	hud.cutbox(place,Color("f6c36c") if hot or gold else Color("587889"),4)
	hud.cutbox(place.grow(-2),Color("b67039") if gold else (Color("375a73") if hot else Color("203e55")),3)
	hud.box(place.position.x+5,place.position.y+2,place.size.x-10,2,Color("ffffff1a"))
	hud.label(txt,place.get_center()+Vector2(0,roundf(sz*0.33)),sz,Paint.FOAM if not gold else Color("fff1b0"),1,2)
