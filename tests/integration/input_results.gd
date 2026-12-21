extends SceneTree
## Exercise the controller with a real session, then with delayed host frames.
const Game=preload("res://game/main.tscn")
var failures:=0
var checks:=0
var codes=[]

func check(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _initialize():
	run.call_deferred()

func change_message(_command,result,_ai):
	# Empty error text and extra success text must not change the decision.
	result.text="操作已完成" if result.ok else ""

func run():
	var app=Game.instantiate()
	app.auto_check=true
	root.add_child(app)
	app.audio.on=false
	app.start(0,7911)
	var session=app.world.session
	session.resolved.connect(change_message)
	app.selection=[app.world.teams[0].lord.id]
	check(app.actions.squad("hold"),"success with display text")
	check(app.last_order=="hold" and app.error.is_empty(),"success feedback")
	check(not app.actions.squad("attack",999999),"failure with empty display text")
	check(app.last_order=="hold" and app.error_timer>0.0,"rejected command is not highlighted")
	check(not app.actions.order("recruit"),"retired command rejected independently of text")
	session.resolved.disconnect(change_message)
	app.lan.host=true
	app.start(0,7911,true)
	var g=app.world
	var lord=g.teams[0].lord
	g.session.resolved.connect(func(cmd,result,ai):
		if not ai and cmd.player_slot==0:codes.append(result.code))
	app.selection=[lord.id]
	var before=g.fingerprint()
	check(app.actions.order("wall~-2~1~1~1"),"obsolete request reaches the host boundary")
	check(app.actions.squad("attack",999999),"invalid target is validated by the session")
	check(app.last_order=="" and g.fingerprint()==before and codes.is_empty(),"no early confirmation")
	app.lan.advance(g)
	check(codes==[&"invalid_group",&"invalid_target"],"delayed rejection codes")
	check(app.last_order=="" and not app.stats[2],"rejected frame has no success feedback")
	check(app.actions.squad("boss"),"queue boss order")
	check(app.last_order=="" and not app.stats[2],"queued order still awaits the host")
	app.lan.advance(g)
	check(codes.back()==&"ok" and app.last_order=="boss" and app.stats[2],"approved frame drives feedback")
	g.session.ai_order(1,"hold~"+str(g.teams[1].lord.id))
	check(app.last_order=="boss","AI does not alter local selection feedback")
	for i in 8:check(app.actions.order("party",-1),"host queue slot "+str(i))
	check(not app.actions.squad("hold") and app.lan.queue.size()==8,"full queue rejects ninth request")
	app.lan.advance(g)
	check(app.last_order=="boss" and app.lan.queue.is_empty(),"unsent order never highlighted")
	app.lan.close()
	check(not app.actions.squad("hold") and app.last_order=="boss","offline send fails")
	app.queue_free()
	await process_frame
	print("INPUT RESULTS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
