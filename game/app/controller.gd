extends RefCounted
## The scene owns its controllers. They share window state and the active session.
var app: Node2D

func _init(root:Node2D):
	app=root
