extends SceneTree
const Visuals=preload("res://game/content/visuals.gd")

const Game=preload("res://game/match.gd")
const Content=preload("res://game/content/catalog.gd")

var failures:=0
var checks:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	var g=Game.new(0,9731,0,0)
	for definition in Content.groups.units:
		if definition.race<=0 or not definition.playable:continue
		var id:=str(definition.id)
		var key:=Visuals.unit_sheet(id)
		var expected_fallback:=id in ["legacy_undead_raider","legacy_elf_deer"]
		check(key.begins_with("generated_units/") or (expected_fallback and key=="0/lancer_run"),"art mapping "+id)
		check(ResourceLoader.exists("res://art/"+key+".png"),"asset exists "+id)
		var texture=load("res://art/"+key+".png") as Texture2D
		check(texture!=null,"texture loads "+id)
		if texture!=null and not expected_fallback:
			check(texture.get_width()==1152 and texture.get_height()==768,"four-direction sheet size "+id)
			var image:=texture.get_image()
			check(image.get_pixel(0,0).a==0,"transparent background "+id)
			for row in 4:
				# `get_used_rect()` describes the complete atlas. Inspect each
				# 192 px row independently so padding in an earlier row cannot
				# make a valid later direction look missing.
				var row_used:=false
				for y in range(row*192,(row+1)*192):
					for x in texture.get_width():
						if image.get_pixel(x,y).a>0:
							row_used=true
							break
					if row_used:break
				check(row_used,"direction row present "+id+"/"+str(row))
	print("UNIT ART ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
