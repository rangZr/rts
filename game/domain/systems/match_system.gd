@tool
extends RefCounted
## Match-owned systems never retain the aggregate after a session is closed.
const R=preload("res://game/rules.gd")
const Content=preload("res://game/content/catalog.gd")
var source: WeakRef

func _init(state):
	source=weakref(state)
