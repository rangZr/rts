extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func dialog(hud):
	var m=hud.app.modal
	hud.box(0,0,1280,720,Color("061226bd"))
	if m in ["lan","lobby"]:
		hud._lan_dialog(m)
		return
	var names={"pause":Zh.LAN_MENU if hud.app.connected else Zh.PAUSED,"confirm":Zh.MAIN_MENU,"settings":Zh.SETTINGS,"help":Zh.MANUAL,"credits":Zh.CREDITS}
	var width=710 if m in ["help","credits"] else 480
	var h=492 if m in ["help","credits","settings"] else (302 if m=="confirm" else 410)
	var r=Rect2(640-width/2,360-h/2,width,h)
	hud.panel(r,Color("142e43"),Color("be9054"))
	var top=r.position.y
	hud.label(names.get(m,""),Vector2(640,top+54),30,Paint.GOLD,1,3)
	for d in [-1,1]:hud.gem(Vector2(640+144*d,top+43),6,Color("d59750"))
	hud.box(r.position.x+24,top+75,r.size.x-48,2,Paint.DIM)
	match m:
		"pause":
			hud.label(Zh.ONLINE_CONTINUES if hud.app.connected else Paint.R.MODES[hud.game.mode]+"   ·   "+Paint.R.clock(hud.game.elapsed),Vector2(640,top+108),17,Paint.MUTED,1)
			var keys=["close","help","settings","title"]
			for i in 4:hud._btn(Rect2(492,top+135+i*59,296,46),keys[i],[Zh.RESUME,Zh.GUIDE,Zh.SETTINGS_BUTTON,Zh.MAIN_MENU][i],i==0,19)
		"confirm":
			var question=Zh.PROGRESS_LOST
			if hud.app.connected:question=Zh.HOST_QUIT if hud.app.lan.host else Zh.PEER_QUIT
			hud.label(question,Vector2(640,top+131),20,Paint.PAPER,1)
			hud._btn(Rect2(457,top+190,172,49),"close",Zh.CONTINUE,true,18)
			hud._btn(Rect2(651,top+190,172,49),"leave",Zh.END_MATCH,false,18)
		"settings":
			var rows=[
				["mute",Zh.SOUND,hud.app.audio.on],["music",Zh.MUSIC,hud.app.audio.music_on],
				["guidance",Zh.HINTS,hud.app.show_info],["edge",Zh.EDGE_SCROLL,hud.app.edge_scroll],
				["hints",Zh.TOOLTIPS,hud.app.tooltips],["fullscreen",Zh.FULL_SCREEN,DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN]
			]
			for i in rows.size():
				var y=top+96+i*48
				hud.label(rows[i][1],Vector2(451,y+23),18,Paint.PAPER)
				hud._btn(Rect2(727,y,95,32),rows[i][0],Zh.ON if rows[i][2] else Zh.OFF,rows[i][2],16)
			hud._btn(Rect2(558,top+417,164,40),"close",Zh.BACK)
		"help":
			var sections=[
				[[Zh.CAMERA,Zh.CAMERA_TEXT],
				[Zh.EDGE,Zh.EDGE_TEXT],
				[Zh.SELECT,Zh.SELECT_TEXT],
				[Zh.ORDERS,Zh.ORDERS_TEXT]],
				[[Zh.BUILDINGS,Zh.BUILDINGS_TEXT],
				[Zh.AUTOMATION,Zh.AUTOMATION_TEXT],
				[Zh.QUEUE,Zh.QUEUE_TEXT]],
				[[Zh.POSTS,Zh.POSTS_TEXT],
				[Zh.CONTEST,Zh.CONTEST_TEXT],
				[Zh.FOG,Zh.FOG_TEXT],
				[Zh.BOSS_FIGHT,Zh.BOSS_FIGHT_TEXT]]
			]
			var page=hud.app.help_page
			for i in 3:
				hud._btn(Rect2(319+218*i,top+92,205,34),"guide"+str(i),[Zh.MANUAL_CAMERA,Zh.MANUAL_BUILD,Zh.MANUAL_FIGHT][i],i==page)

			for i in 4:
				var it=sections[page][i]
				hud.label(it[0],Vector2(324,top+164+i*62),18,Paint.CYAN)
				hud.label(it[1],Vector2(324,top+190+i*62),16,Paint.PAPER)
			hud._btn(Rect2(550,top+424,180,39),"close",Zh.OK)
		"credits":
			var lines=[
				[Zh.CREDIT_TOWN,"Pixel Frog   ·   Tiny Swords"],[Zh.CREDIT_HERO,"Onfe   ·   Horse Sprite With Rider"],
				[Zh.CREDIT_BOSS,"larchrow   ·   Boss Monsters"],
				[Zh.CREDIT_CROPS,"Willosuna    /    Mira Forge"],[Zh.CREDIT_FONT,"TakWolf   ·   Fusion Pixel Font"],
				[Zh.CREDIT_ENGINE,"Godot Engine   ·   godotengine.org/license"]
			]
			for i in lines.size():
				hud.label(lines[i][0],Vector2(332,top+117+40*i),16,Paint.MUTED)
				hud.label(lines[i][1],Vector2(517,top+117+40*i),16,Paint.PAPER)
			hud.label(Zh.CREDIT_AUDIO,Vector2(640,top+392),15,Paint.MUTED,1)
			hud._btn(Rect2(558,top+423,164,40),"close",Zh.BACK)

static func lan_dialog(hud,m:String):
	var room=hud.app.lan
	hud.panel(Rect2(330,118,620,484),Color("142e43"),Color("be9054"))
	var waiting=room.status=="connecting"
	hud.label(Zh.LAN if m=="lan" else Zh.LOBBY,Vector2(640,172),28,Paint.GOLD,1,3)
	for d in [-1,1]:hud.gem(Vector2(640+125*d,162),6,Paint.GOLD)
	hud.box(358,194,564,2,Paint.DIM)
	if m=="lan":
		if waiting:
			hud.label(Zh.CONNECTING,Vector2(640,326),22,Paint.CYAN,1)
			hud.label(hud.app.ip_input,Vector2(640,373),19,Paint.FOAM,1)
			hud._btn(Rect2(552,526,176,43),"lan_cancel",Zh.CANCEL_JOIN)
			return
		hud.label(Zh.HOST_ROOM,Vector2(373,237),20,Paint.CYAN)
		hud.label(Zh.JOIN_HINT,Vector2(373,266),15,Paint.MUTED)
		var addr=hud.app.addresses[hud.app.address_index] if not hud.app.addresses.is_empty() else "127.0.0.1"
		hud._btn(Rect2(373,280,321,42),"lan_address",addr+(Zh.CHANGE_IP if hud.app.addresses.size()>1 else ""),false,17)
		hud._btn(Rect2(713,280,192,42),"lan_create",Zh.HOST_ROOM,true,18)
		hud.box(373,345,532,2,Paint.DIM)
		hud.label(Zh.JOIN_FRIEND,Vector2(373,382),20,Paint.CYAN)
		hud.label(Zh.IP_HINT,Vector2(373,411),15,Paint.MUTED)
		hud.cutbox(Rect2(373,426,321,43),Paint.DIM)
		hud.cutbox(Rect2(375,428,317,39),Paint.EDGE)
		var text=hud.app.ip_input+("_" if int(hud.time*2)%2==0 else "")
		hud.label(text,Vector2(390,455),20,Paint.FOAM)
		hud._btn(Rect2(644,432,42,30),"lan_clear",Zh.CLEAR,false,14)
		hud._btn(Rect2(713,426,192,43),"lan_join",Zh.JOIN,false,18)
		hud.label(hud.app.net_error if hud.app.net_error!="" else Zh.LAN_NOTICE,Vector2(640,501),16,Paint.DANGER if hud.app.net_error!="" else Paint.MUTED,1)
		hud._btn(Rect2(556,533,168,40),"close",Zh.BACK)
	else:
		hud.label(Paint.R.MAPS[room.map_id]+Zh.HOST_ADDRESS+room.ip,Vector2(640,226),17,Paint.CYAN,1)
		for i in 4:
			var p=Vector2(374+(i%2)*274,247+int(i/2)*63)
			var live=room.mask&(1<<i)!=0
			hud.cutbox(Rect2(p,Vector2(259,53)),Color("22455b") if live else Color("10263d"))
			hud.gem(p+Vector2(21,26),7,Paint.R.TINT[i])
			hud.label(Paint.R.LORDS[i],p+Vector2(39,33),18,Paint.R.TINT[i])
			var tag=Zh.HOST if i==0 else (Zh.PLAYER if live else Zh.AI)
			if i==room.slot:tag+=Zh.SELF
			hud.label(tag,p+Vector2(238,33),16,Paint.FOAM if live else Paint.MUTED,2)
		for i in 3:
			var hot=room.mode_selected==i
			hud._btn(Rect2(374+i*181,392,170,42),"lan_mode"+str(i),Paint.R.MODES[i],hot,17)
		var tip=Zh.HOST_HINT if room.host else Zh.WAIT_START
		hud.label(tip,Vector2(640,473),17,Paint.MUTED,1)
		if room.host:
			hud._btn(Rect2(430,518,194,47),"lan_play",Zh.START_GAME,true,18)
			hud._btn(Rect2(655,518,194,47),"lan_cancel",Zh.CLOSE_ROOM,false,18)
		else:hud._btn(Rect2(550,518,180,47),"lan_cancel",Zh.LEAVE_ROOM,false,18)
