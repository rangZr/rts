extends SceneTree
## Cover flow regression. The selected race must survive the menu transition
## and become the player team's simulation race.
const Game=preload("res://game/main.tscn")
var app
var checks:=0
var failures:=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg," screen=",app.screen," race=",app.race_select)

func frames(n:=3):
	for i in n:await process_frame

func click(p:Vector2):
	var down=InputEventMouseButton.new()
	down.position=p
	down.button_index=MOUSE_BUTTON_LEFT
	down.pressed=true
	root.push_input(down,true)
	var up=down.duplicate()
	up.pressed=false
	root.push_input(up,true)

func _initialize():
	run.call_deferred()

func run():
	app=Game.instantiate()
	app.auto_check=true
	root.add_child(app)
	await frames(6)
	check(app.screen=="title","new vertical cover opens")
	# Start entry is the first equal-sized middle menu button.
	click(Vector2(865,200))
	await frames()
	check(app.screen=="mode_select","start opens mode selection")
	click(Vector2(640,220))
	await frames()
	check(app.screen=="setup" and app.menu_mode==0,"quick mode opens setup")
	# Each mode card must lead to the same race/map setup page.
	for mode in [1,2]:
		app.title()
		await frames()
		click(Vector2(865,200))
		await frames()
		click(Vector2(640,220+mode*112))
		await frames()
		check(app.screen=="setup" and app.menu_mode==mode,"mode setup "+str(mode))
	for race in 4:
		if race>0:
			# Return to setup from the fresh title flow for each independent race.
			app.title()
			await frames()
			click(Vector2(865,200))
			await frames()
			click(Vector2(640,220))
			await frames()
		click(Vector2(280,230+race*104))
		await frames()
		check(app.screen=="setup" and app.race_select==race,"select race "+str(race))
		click(Vector2(980,607))
		await frames()
		check(app.screen=="battle" and app.world.teams[0].race==race,"race enters simulation "+str(race))
		check(app.world.teams[0].people.any(func(u):return u.kind in ["sword","bow","spear"]),"race has combat roster "+str(race))
		if race==0:
			check(app.card_count(0)==7,"human building deck includes mill and excludes landmarks")
			check(app.card_count(4)==4,"human landmark deck is independent")
			check(app.card(4,0)=="human_ironworks" and app.card(4,3)=="human_cathedral","landmark cards use unique IDs")
		else:
			check(app.card_count(4)==4,"legacy races expose four landmark cards")
			check(app.card(4,0)!="" and app.card(4,3)!="","legacy landmark cards use unique IDs")
	print("MENU ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
