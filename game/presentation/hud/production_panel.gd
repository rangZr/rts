extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func production_selection(hud,building_kind:String):
	var o=hud.app.selected
	var academy:=building_kind=="school"
	hud.label((Zh.SCHOOL if academy else Zh.BARRACKS)+Zh.TRAIN_UNITS,Vector2(215,571),18,Paint.GOLD,0)
	hud.label(Zh.HP_DETAIL%[o.hp,o.max],Vector2(1008,571),13,Paint.FOAM,2)
	var roster:Array=hud.game.roster_for_building(hud.home,building_kind)
	# Show every unit that belongs to this production building in one compact row.
	# The cards stay inside the command rail and leave the detail column clear.
	var card_width:=96.0
	var gap:=4.0
	for i in roster.size():
		var card_x:=204.0+i*(card_width+gap)
		var title=hud.game.production_card(hud.home.id,roster[i]).name
		hud._card(roster[i],Rect2(card_x,586,card_width,78),str(i+1),true,title)
	var queue=[]
	for tr in hud.home.trains:
		queue.append(Zh.PRODUCING+hud.game.unit_label(hud.home,str(tr.role))+Zh.SECONDS%float(tr.remain))
	for item in hud.home.train_queue:
		queue.append(Zh.WAITING+hud.game.unit_label(hud.home,str(item.role)))
	hud.label(Zh.TRAIN_QUEUE%queue.size(),Vector2(215,677),13,Paint.CYAN,0)
	for i in mini(queue.size(),8):
		var col=i%4
		var row=int(i/4)
		hud._btn(Rect2(204+col*205,679+row*16,198,15),"cancel_train"+str(i),queue[i].left(27),false,10)
