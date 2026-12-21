extends SceneTree
## The retired wall system must not leak into the player-facing command deck.
const R=preload("res://game/rules.gd")
var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func _initialize():
	for deck in R.DECK:
		check(not deck.has("wall"),"wall absent from build deck")
		check(not deck.has("gate"),"gate absent from build deck")
	for labels in R.DECK_LABELS:
		for text in labels:
			check(not (str(text).contains("城墙") or str(text).contains("城门")),"retired wall label absent")
	check(not R.LABELS.has("城墙"),"wall absent from category labels")
	print("UI WALL REMOVED ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
