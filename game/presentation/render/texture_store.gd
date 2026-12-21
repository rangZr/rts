@tool
extends RefCounted
## Only the view owns loaded resources. Cache valid textures, never a null load.
const Visuals=preload("res://game/content/visuals.gd")
var _textures: Dictionary = {}

func texture(key: String) -> Texture2D:
	if _textures.has(key):return _textures[key]
	var path="res://art/"+key+".png"
	var image=load(path) as Texture2D if ResourceLoader.exists(path) else null
	if image==null:
		push_error("Missing required texture "+path)
		return null
	_textures[key]=image
	return image
