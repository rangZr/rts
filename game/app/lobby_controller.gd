extends "res://game/app/controller.gd"
## Lobby interaction and connection changes. Transport lives under infrastructure/net.
const Room=preload("res://game/infrastructure/net/lan_session.gd")

func poll_lan(dt:float):
	if app.lan.status=="offline" and app.lan.problem=="":return
	app.lan.poll(dt)
	if app.lan.status=="starting":
		app.flow.start(app.lan.mode,app.lan.seed_value,true,app.lan.race_select)
	elif app.lan.status=="lobby" and app.modal!="lobby":
		app.menu.dialog("lobby")
	elif app.lan.problem!="":
		var issue=app.lan.problem
		app.lan.problem=""
		if app.screen in ["result","finish"]:return
		if app.connected:app.flow.title()
		app.menu.dialog("lan")
		app.net_error=issue

func lan_ui(code:String):
	app.net_error=""
	match code:
		"lan":
			app.lan.close()
			app.addresses=Room.addresses()
			app.address_index=0
			app.lan.mode_selected=0
			app.lan.map_id=app.map_id
			app.ip_input=""
			app.menu.dialog("lan")
		"lan_address":
			if app.addresses.size()>0:app.address_index=(app.address_index+1)%app.addresses.size()
		"lan_create":
			if app.addresses.size()>0 and app.lan.create(app.addresses[app.address_index]):app.menu.dialog("lobby")
		"lan_join":
			app.lan.join(app.ip_input)
		"lan_cancel":
			app.lan.close()
			app.menu.dialog("lan")
		"lan_play":
			app.lan.race_select=app.race_select
			app.lan.begin(app.lan.mode_selected)
		"lan_clear":app.ip_input=""
		_:
			if code.begins_with("lan_mode"):app.lan.select_mode(int(code.right(1)))

func type_ip(event:InputEventKey):
	var code=event.keycode
	if code in [KEY_ENTER,KEY_KP_ENTER]:lan_ui("lan_join")
	elif code==KEY_BACKSPACE:app.ip_input=app.ip_input.left(maxi(0,app.ip_input.length()-1))
	elif code==KEY_DELETE:app.ip_input=""
	elif event.ctrl_pressed and code==KEY_V:
		var entry=DisplayServer.clipboard_get().strip_edges()
		if Room.private_ip(entry):app.ip_input=entry
	elif app.ip_input.length()<15:
		if code>=KEY_0 and code<=KEY_9:app.ip_input+=str(code-KEY_0)
		elif code>=KEY_KP_0 and code<=KEY_KP_9:app.ip_input+=str(code-KEY_KP_0)
		elif code in [KEY_PERIOD,KEY_KP_PERIOD]:app.ip_input+="."
