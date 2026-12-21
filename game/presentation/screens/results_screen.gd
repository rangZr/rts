extends RefCounted
const Zh=preload("res://game/content/text/zh_cn.gd")
const Paint=preload("res://game/presentation/theme/palette.gd")

static func results(hud):
	hud.box(0,0,1280,720,Color("04142bc9"))
	var win=hud.game.winner
	var f=hud.game.teams[win]
	hud.panel(Rect2(230,54,820,612),Color("122b40fa"),Color("b49056"))
	hud.crown(Vector2(640,109),1.72)
	hud.banner_text(Paint.R.LORDS[win]+Zh.CROWNED if win==hud.game.viewer else Paint.R.LORDS[win]+Zh.VICTORY,Vector2(640,176),43,Paint.GOLD if win==hud.game.viewer else Paint.R.TINT[win])
	var last=hud.game.logbook[0]
	hud.label(Zh.WIN_MESSAGE%[Paint.R.LORDS[win],Paint.R.NAME[hud.game.lethal],last.amount,Paint.R.clock(hud.game.elapsed)],Vector2(640,216),19,Paint.PAPER,1)
	hud.box(268,238,744,2,Paint.DIM)
	hud.label(Zh.LAST_FIGHT,Vector2(275,278),20,Paint.GOLD)
	hud.label(Zh.TOTAL_DAMAGE,Vector2(743,278),20,Paint.GOLD)
	var logs=hud.game.logbook.slice(0,6)
	logs.reverse()
	for i in logs.size():
		var e=logs[i]
		var y=318+i*36
		if e.hp==0:hud.cutbox(Rect2(266,y-24,435,34),Color("533f33"))
		var clock_s="%02d:%05.2f"%[int(e.when/60.0),fmod(e.when,60.0)]
		hud.label(clock_s,Vector2(276,y),16,Paint.MUTED)
		hud.label(Paint.R.LORDS[e.team],Vector2(373,y),17,Paint.R.TINT[e.team])
		hud.label(Paint.R.NAME[e.kind],Vector2(433,y),16,Paint.PAPER)
		hud.label("−%d"%e.amount,Vector2(581,y),16,Paint.PAPER,2)
		hud.label(Zh.REMAINING%e.hp if e.hp>0 else Zh.FINAL_BLOW,Vector2(684,y),16,Paint.GOLD if e.hp==0 else Paint.MUTED,2)
	var total=hud.game.opening_hp
	for i in 4:
		var t=hud.game.teams[i]
		var y=318+i*48
		hud.label(Paint.R.LORDS[i],Vector2(744,y),16,Paint.R.TINT[i])
		hud.label(str(t.score),Vector2(910,y),16,Paint.FOAM,2)
		hud.label("%.1f%%"%(100.0*t.score/total),Vector2(1005,y),16,Paint.MUTED,2)
		hud.gauge(Rect2(744,y+8,260,9),float(t.score)/total,Paint.R.TINT[i])
	hud.label(Zh.STATS%[hud.home.jobs_done,hud.home.kills,hud.home.best],Vector2(640,552),16,Paint.MUTED,1)
	hud._btn(Rect2(357,584,184,48),"again",Zh.SINGLE_REMATCH if hud.app.connected else Zh.REMATCH,true,19)
	hud._btn(Rect2(548,584,184,48),"start2",Zh.PRACTICE,false,19)
	hud._btn(Rect2(739,584,184,48),"title",Zh.MAIN_MENU,false,19)

static func chart(hud):
	# Strategic side panels were removed. Positioning and commands now use the
	# compact minimap and the normal world view only.
	return
