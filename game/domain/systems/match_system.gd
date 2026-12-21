@tool
extends RefCounted
const Model=preload("res://game/domain/model/types.gd")
## Match-owned systems never retain the aggregate after a session is closed.
const R=preload("res://game/rules.gd")
const Content=preload("res://game/content/catalog.gd")
const CENTER=Vector2(0,-34)
var _owner: WeakRef

func _init(state):
	_owner=weakref(state)
