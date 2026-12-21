@tool
extends Node2D
## Shared drawing language for the map, command deck and title screen.
const R = preload("res://game/rules.gd")
const INK := Color("102137")
const EDGE := Color("0a172b")
const PAPER := Color("fff0cc")
const FOAM := Color("f6fcff")
const MUTED := Color("adc7d6")
const GOLD := Color("ffcf74")
const CYAN := Color("74eadf")
const DIM := Color("33516a")
const RUST := Color("b36136")
const MOSS := Color("a2e87c")
const DANGER := Color("ff9076")
const TXT := preload("res://art/type/pixel.ttf")
var textures:Dictionary={}
var app
var time:=0.0

func _ready():
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED

func tex(key:String)->Texture2D:
	if not textures.has(key):
		textures[key]=load("res://art/"+key+".png")
	return textures[key]

func box(x:float,y:float,w:float,h:float,col:Color):
	if w<=0 or h<=0:return
	draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),col)

func gem(v:Vector2,r:float,col:Color):
	draw_colored_polygon(PackedVector2Array([v-Vector2(0,r),v+Vector2(r,0),v+Vector2(0,r),v-Vector2(r,0)]),col)

func oval(v:Vector2,r:Vector2,col:Color):
	draw_set_transform(v,0,Vector2(1,r.y/r.x))
	draw_circle(Vector2.ZERO,r.x,col)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func rim(v:Vector2,r:Vector2,col:Color,w:=2.0,portion:=1.0,offset:=0.0):
	draw_set_transform(v,0,Vector2(1,r.y/r.x))
	draw_arc(Vector2.ZERO,r.x,offset,offset+TAU*portion,42,col,w)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func picture(key:String,p:Vector2,s:float=1.0,tint:Color=Color.WHITE,anchor:=Vector2(0.5,0.5)):
	var img=tex(key)
	var sz=img.get_size()*s
	draw_texture_rect(img,Rect2((p-sz*anchor).round(),sz.round()),false,tint)

func cut(key:String,dst:Rect2,src:Rect2,tint:Color=Color.WHITE):
	draw_texture_rect_region(tex(key),dst,src,tint,false,true)

func anim(key:String,p:Vector2,cell:Vector2,frame:int,s:float=1.0,anchor:=Vector2(0.5,0.5),flip:=false,tint:=Color.WHITE,row:=0):
	var img=tex(key)
	var columns=maxi(1,int(img.get_width()/cell.x))
	var src=Rect2(Vector2(posmod(frame,columns),row)*cell,cell)
	var dst=Rect2((p-cell*s*anchor).round(),(cell*s).round())
	if flip:dst.size.x=-dst.size.x
	draw_texture_rect_region(img,dst,src,tint,false,true)

func icon(key:String,p:Vector2,size:float=27,tint:Color=Color.WHITE):
	var idx=0
	match key:
		"gold":idx=3
		"wood":idx=2
		"food":idx=4
		"ore":idx=6
		"build":idx=1
		"sword":idx=5
		"info":idx=11
		"music":idx=12
		"cog":idx=10
	if idx>0:picture("ui/i"+str(idx),p,size/55.0,tint)
	else:picture(key,p,size/tex(key).get_width(),tint)

func label(s:String,p:Vector2,size:=16,col:=FOAM,align:=0,outline:=0,line_col:=INK,max_w:float=-1.0):
	# Use a baseline so UI remains stable when numbers change.
	if s.is_empty():return
	var width=TXT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var start=p.round()
	if align==1:start.x-=roundf(width*0.5)
	elif align==2:start.x-=width
	if outline>0:draw_string_outline(TXT,start,s,HORIZONTAL_ALIGNMENT_LEFT,max_w,size,outline,line_col)
	draw_string(TXT,start,s,HORIZONTAL_ALIGNMENT_LEFT,max_w,size,col)

func banner_text(s:String,p:Vector2,size:int,col:Color=GOLD):
	label(s,p+Vector2(0,5),size,Color("713831"),1,9,EDGE)
	label(s,p+Vector2(0,3),size,Color("aa572b"),1,5,EDGE)
	label(s,p,size,col,1,2,EDGE)

func cutbox(r:Rect2,c:Color,n:int=4):
	var p=r.position
	var q=r.end
	if r.size.y<2*n or r.size.x<2*n:
		draw_rect(r,c)
		return
	box(p.x+n,p.y,r.size.x-2*n,n,c)
	box(p.x,p.y+n,r.size.x,r.size.y-2*n,c)
	box(p.x+n,q.y-n,r.size.x-2*n,n,c)

func panel(r:Rect2,fill:=Color("183148"),edge:=Color("8a6946"),shade:=true):
	if shade:cutbox(Rect2(r.position+Vector2(0,4),r.size),Color("07112389"),6)
	cutbox(r,EDGE,6)
	cutbox(r.grow(-2),edge,5)
	cutbox(r.grow(-4),INK,4)
	cutbox(r.grow(-6),fill,3)
	box(r.position.x+10,r.position.y+6,r.size.x-20,2,Color(0.9,1,1,0.09))

func gauge(r:Rect2,f:float,col:Color,bg:=EDGE):
	cutbox(r,bg,2)
	var length=roundf((r.size.x-4)*clampf(f,0.0,1.0))
	if length>0:
		box(r.position.x+2,r.position.y+2,length,r.size.y-4,col.darkened(0.27))
		box(r.position.x+2,r.position.y+2,length,r.size.y-6,col)
		box(r.position.x+2,r.position.y+2,length,2,col.lightened(0.30))

func crown(p:Vector2,scale_factor:float=1.0):
	draw_set_transform(p,0,Vector2.ONE*scale_factor)
	var outline=PackedVector2Array([Vector2(-17,-9),Vector2(-9,-4),Vector2(-5,-4),Vector2(0,-14),Vector2(5,-4),Vector2(9,-4),Vector2(17,-9),Vector2(13,9),Vector2(-13,9)])
	draw_colored_polygon(outline,Color("754125"))
	draw_polyline(outline,INK,3.0)
	for x in range(-14,15,2):
		var h=10-abs(x)*2 if abs(x)<=6 else int(abs(x)*1.06)-8
		box(x,-h,2,4+h,Color("ef9833"))
		box(x,-h,2,2,Color("ffe494"))
	box(-12,3,26,4,GOLD)
	box(-12,3,26,1,Color("fffac5"))
	gem(Vector2(1,1),4,Color("973042"))
	gem(Vector2(1,0),2,Color("ff6665"))
	draw_set_transform(Vector2.ZERO)
