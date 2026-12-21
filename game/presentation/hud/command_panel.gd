extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func bottom(hud):
	# The lower HUD is split into a population/resource rail, a category tray,
	# and an isolated spell tray. The category tray starts collapsed and opens
	# only after a category is clicked.
	var lord_context=hud.app.context_ui and hud.app.selected!=null and hud.app.selected.kind=="lord" and hud.app.selection.size()==1
	var rail=Rect2(14,542,170,169)
	var tray=Rect2(190,542,1076 if lord_context else 828,169)
	var spells=Rect2(1024,542,242,169)
	hud._block(rail);hud._block(tray)
	if not lord_context:hud._block(spells)
	hud.panel(rail,Color("10263bf9"),Color("866843"))
	hud.panel(tray,Color("10263bf9"),Color("866843"))
	if not lord_context:hud.panel(spells,Color("10263bf9"),Color("866843"))
	hud.label(Zh.POPULATION,Vector2(99,568),17,Paint.GOLD,1)
	hud.label(Zh.POPULATION_TOTAL%[hud.home.villagers,hud.home.civilian_cap,hud.home.army_supply,hud.home.military_cap],Vector2(99,588),11,Paint.FOAM,1)
	hud.cutbox(Rect2(31,596,136,97),Color("0c243be9"),4)
	var rail_y=613
	for i in 4:
		var resource_key:String=("soul" if hud.home.race==3 and i==3 else ["gold","wood","ore","food"][i])
		var value:int=int(floor(maxf(0.0,hud.home.soul if resource_key=="soul" else hud.home.res[i])))
		if resource_key=="soul":
			hud.gem(Vector2(57,rail_y),8,Color("b487d7"))
			hud.gem(Vector2(57,rail_y),4,Color("ead5ff"))
		else:
			hud.icon(resource_key,Vector2(57,rail_y),25)
		hud.label(str(value),Vector2(104,rail_y+6),18,Paint.PAPER,1,1)
		rail_y+=23
	hud.label(Zh.SOUL if hud.home.race==3 else Zh.RESOURCES,Vector2(99,680),10,Paint.MUTED,1)
	var supply=hud.home.army_supply
	var limit=hud.home.military_cap
	var ratio=float(supply)/maxf(1.0,float(limit))
	var upkeep=Zh.NO_UPKEEP if ratio<=0.60 else (Zh.LOW_UPKEEP if ratio<=0.85 else Zh.HIGH_UPKEEP)
	hud.label(Zh.ARMY_SUPPLY%[supply,upkeep],Vector2(99,696),10,Paint.CYAN if ratio<=0.60 else Paint.GOLD,1)
	if hud.home.race in [0,2]:
		hud._btn(Rect2(25,702,67,18),"worker_auto_toggle",Zh.AUTO+(Zh.ON if hud.home.worker_auto else Zh.OFF),hud.home.worker_auto,10)
		hud._btn(Rect2(95,702,70,18),"focus_next",Zh.FOCUS+str(hud.home.labor_focus),false,9)
	var tab_count=5 if hud.home.race==0 else 4
	var tab_hotkeys=["B","T","G","K","L"]
	var contextual_selection=hud.app.context_ui and hud.app.selected!=null
	if not contextual_selection:
		for i in tab_count:
			hud._btn(Rect2(204+145*i,550,137,30),"tab"+str(i),Paint.R.LABELS[i]+"  "+tab_hotkeys[i],hud.app.current_tab==i and hud.app.command_expanded,15)
	# Walls remain in the simulation compatibility layer, but they are removed
	# from the player-facing command HUD.  This guard also keeps an old save or
	# a network packet from reopening the retired wall panel.
	var contextual_building=hud.app.selected!=null and (hud.app.selected.has_hp) and hud.app.selected.kind!="lord" and hud.app.selected.kind!="wall"
	if contextual_building:
		hud._building_info_right()
	elif not lord_context:
		hud.label(Zh.SPELLS,Vector2(1145,568),16,Paint.CYAN,1)
		hud._card("thunder",Rect2(1028,587,74,118),"Q",true,Zh.THUNDER)
		hud._card("meteor",Rect2(1105,587,74,118),"R",true,Zh.METEOR)
		hud._card("verdict",Rect2(1182,587,74,118),"X",true,Zh.VERDICT)
	if hud.app.context_ui and hud.app.selected!=null and hud.app.selected.kind in ["camp","school"] and hud.app.selected.team==hud.home.id:
		hud._production_selection(str(hud.app.selected.kind))
	elif hud.app.context_ui and hud.app.selected!=null:
		hud._selection()
	elif hud.app.command_expanded:
		var n=hud.app.cards.size()
		if hud.app.current_tab==4:
			# Landmark cards are their own progression view. Age II is on the
			# left and age III is on the right, with a clear progression arrow
			# between them. They are never mixed into the normal building deck.
			hud.label(Zh.AGE_TWO,Vector2(372,600),14,Paint.GOLD,1,2)
			hud.label("→",Vector2(606,665),30,Paint.GOLD,1,2)
			hud.label(Zh.AGE_THREE,Vector2(836,600),14,Paint.GOLD,1,2)
			for j in 2:
				var left_i=j
				var right_i=j+2
				var left_k=hud.app.cards[left_i]
				var right_k=hud.app.cards[right_i]
				hud._card(left_k,Rect2(204+j*180,612,170,88),str(left_i+1),false,hud.app.card_labels[left_i])
				hud._card(right_k,Rect2(654+j*165,612,160,88),str(right_i+1),false,hud.app.card_labels[right_i])
		elif hud.app.current_tab in [0,3]:
			# Buildings and technologies can have ten cards in V2. Keep five
			# columns inside the tray so the final two cards never slide under
			# the spell panel.
			var card_width=158
			var gap=5
			for i in n:
				var col=i%5
				var row=int(i/5)
				var k=hud.app.cards[i]
				hud._card(k,Rect2(204+col*(card_width+gap),586+row*58,card_width,55),str(i+1),false,hud.app.card_labels[i])
		else:
			var width=96 if hud.app.current_tab==2 else 118
			var gap=6 if hud.app.current_tab==2 else 8
			for i in n:
				var k=hud.app.cards[i]
				hud._card(k,Rect2(204+i*(width+gap),586,width,119),str(i+1),false,hud.app.card_labels[i])
	if hud.app.context_ui and not hud.app.selection.is_empty() and not (hud.app.selection.size()==1 and hud.app.selected!=null and hud.app.selected.kind=="lord"):
		for i in 3:hud._btn(Rect2(730+i*96,606,90,40),"stance"+str(i),Paint.R.STANCES[i],hud.app.selected.stance==i,14)
		hud._btn(Rect2(730,654,90,41),"halt",Zh.STOP,false,14)
		hud._btn(Rect2(826,654,90,41),"to_boss",Zh.ATTACK_BOSS,false,14)
		hud._btn(Rect2(922,654,90,41),"next_post",Zh.NEAREST_POST,false,14)
	if hud.app.placement!="" or hud.app.flag_mode:
		# Wall placement is retired from the UI.  Keep the simulation command
		# available for compatibility tests, while never drawing its old hint.
		if hud.app.placement=="wall":return
		var text=Zh.PLACE_RALLY if hud.app.flag_mode else (Zh.BUILD+Paint.R.NAME[hud.app.placement]+Zh.PLACE_BUILDING)
		if hud.app.placement!="" and not hud.blocked(hud.app.mouse) and hud.app.site_issue!="":
			text=hud.app.site_issue+Zh.RIGHT_CANCEL
		elif hud.app.placement=="bolt":
			text=Zh.BOLT_FLIGHT%hud.game.placement_flight
		hud.cutbox(Rect2(407,512,465,36),Color("102539ef"),4)
		hud.label(text,Vector2(640,536),16,Paint.PAPER,1)
	# Formation slots are shown beside the lord portrait in _top(). Keeping the
	# lower command rail clear gives the building, troop and technology cards
	# their full width.
