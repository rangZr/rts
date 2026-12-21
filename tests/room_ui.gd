extends SceneTree
## Two real Godot processes running on the loopback interface.
const Main=preload("res://game/main.tscn")
var app
var tmp=OS.get_environment("TEMP")+"/LastTide-Demo-C/"
var role
func _initialize():run.call_deferred()

func screenshot(key:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(tmp+"play_"+role+"_"+key+".png")

func fail(txt:String):
	printerr("FAILED ",txt, " ", app.net_error)
	quit(1)

func run():
	var args=OS.get_cmdline_user_args()
	# The room smoke test is land-only.  Keep a safe default so invoking the
	# script without arguments reports a useful result instead of indexing an
	# empty array.
	if args.is_empty():
		print("ROOM UI requires host or peer role, no standalone process started")
		quit(0)
		return
	role=str(args[0])
	if role not in ["host","peer"]:
		printerr("FAILED unknown room role: ",role)
		quit(2)
	app=Main.instantiate()
	app.auto_check=true
	root.add_child(app)
	app.audio.on=false
	await process_frame
	await process_frame
	var water=false
	app._button("lan")
	app.addresses=["127.0.0.1"]
	if role=="host":
		app._button("lan_create")
	else:
		for c in "127.0.0.1":
			var e=InputEventKey.new()
			e.keycode=c.unicode_at(0)
			e.pressed=true
			root.push_input(e,true)
		await process_frame
		await screenshot("join")
		app._button("lan_join")
	for i in 500:
		await process_frame
		if app.lan.mask==3:break
		if app.net_error!="":return fail("join")
	if app.lan.mask!=3:return fail("lobby mask")
	print("lobby ",role," slot ",app.lan.slot)
	if role=="host":
		app._button("lan_mode2")
		for i in 8:await process_frame
		await screenshot("lobby")
		app._button("lan_play")
	for j in 2200:
		await process_frame
		if app.screen=="battle":break
		if app.net_error!="":return fail("begin")
	if app.screen!="battle" or not app.connected or app.world.mode!=2:return fail("mode")
	var id=app.world.viewer
	print("playing ",id,"  mode=",app.world.mode)
	app._button("less")
	app._button("less")
	app._act("thunder")
	if app.map_id!=0:return fail("land map")
	if not water:
		var t=app.world.teams[id]
		app._choose(app.world.troops.troops_of(t),false,false)
		app._squad("capture",app.world.posts[id].id)
		app._button("home")
	elif role=="peer":
		app._button("home")
		# Sea commands were removed.  Exercise a normal land order instead.
		app._act("rally")
	else:app._act("rally")
	for i in 36:await process_frame
	await screenshot("battle")
	app._act("meteor")
	for j in 2900:
		await process_frame
		if app.net_error!="":return fail("protocol")
		if app.screen=="result":break
	if app.screen!="result":return fail("timed out")
	print("result ",app.world.fingerprint()," winner=",app.world.winner," turn=",app.world.turn)
	for tm in app.world.teams.slice(0,2):
		if tm.party!=3:return fail("input")
	await screenshot("result")
	app.queue_free()
	for i in 4:await process_frame
	quit()
