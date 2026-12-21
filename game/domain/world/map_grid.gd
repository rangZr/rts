@tool
extends RefCounted
const REGION=Rect2i(-64,-64,128,128)
const DIRS=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const HALF=4096

static func center(c:Vector2i)->Vector2:
	return Vector2(c)*64.0+Vector2(32,32)

static func tile(p:Vector2)->Vector2i:
	return Vector2i((p/64).floor())
