extends SceneTree
const Scene=preload("res://game/main.tscn")
const Inputs=preload("res://game/app/hud_inputs.gd")
const Catalog=preload("res://game/content/catalog.gd")
var app
var hud
var failures:=0
var checks:=0
var size_px:Vector2i

func _initialize():
	run.call_deferred()

func check(ok: bool, label: String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",size_px," ",label)

func button(id:String)->Rect2:
	for b in hud.buttons:
		if b[1]==id:return b[0]
	return Rect2()

func label_box(needle:String)->Rect2:
	for pair in hud.text_boxes:
		if pair[0].contains(needle) and pair[1].position.y>=535:return pair[1]
	return Rect2()

func visible(rect:Rect2)->bool:
	var physical=state_transform()*rect
	return rect.has_area() and Rect2(Vector2.ZERO,Vector2(size_px)).encloses(physical)

func state_transform()->Transform2D:
	var ratio=minf(size_px.x/1280.0,size_px.y/720.0)
	return Transform2D(0,Vector2.ONE*ratio,0,(Vector2(size_px)-Vector2(1280,720)*ratio)*0.5)

func select(entity, soldier: bool):
	app.selected=entity
	app.selection=[entity.id] if soldier else []
	app.context_ui=true
	hud.present(app.world.session.read_view(Inputs.capture(app)))
	for i in 3:await process_frame
	check(hud.app.selected.id==entity.id,"selected ID refresh")
	check(hud.app.is_read_only() and hud.app.selected.is_read_only(),"detached selection")
	for b in hud.buttons:
		if b[0].position.y>=530:
			check(b[1] not in ["close","cancel","dismiss","close_info","close_context"],"no stale close button")

func inspect_size(size: Vector2i):
	size_px=size
	root.size=size
	app.start(0,7712)
	app.set_process(false)
	var g=app.world
	var team=g.teams[0]
	team.hero_level=8
	team.hero_xp=799
	team.items=["iron_seal","royal_banner","tide_lens"]
	team.hero_cool.hero3=45.0
	await select(team.lord,true)
	check(root.size==size,"viewport size "+str(root.size))
	var name=label_box(Catalog.groups.heroes[0].name.left(4))
	var xp=label_box("经验 799 / 800")
	check(visible(name) and visible(xp),"name and experience in bounds")
	check(Rect2(535,547,349,160).encloses(xp),"experience column")
	var gauges=0
	for bar in hud.bar_boxes:
		if bar.position.y<542:continue
		gauges+=1
		check(not name.intersects(bar) and not xp.intersects(bar),"name and experience clear of gauges")
		for slot in 3:check(not button("lord_item"+str(slot)).intersects(bar),"equipment clear of bars")
	check(gauges>=2,"health and experience drawn")
	for slot in 3:
		var skill=button("hero"+str(slot+1))
		check(visible(skill) and Rect2(890,549,368,158).encloses(skill),"unclipped ability "+str(slot))
		check(visible(button("lord_item"+str(slot))),"equipment in bounds")
	var frame=hud.game
	var prior=team.res[0]
	team.res[0]+=1
	check(frame.teams[0].res[0]==prior and frame.teams[0].res.is_read_only() and frame.lookup.is_read_only(),"frozen frame")
	check(frame.teams.is_read_only() and frame.teams[0].people.is_read_only() and frame.teams[0].lord.is_read_only(),"no live entity reference")
	var camp=g.economy.first(team,"camp")
	team.res=[999,999,999,999]
	for i in 2:g.construction.make(team,"house",Vector2i(-9+2*i,5),true)
	for i in 8:check(g.session.order(0,"human_spearman").ok,"enqueue "+str(i))
	await select(camp,false)
	check(not button("hero1").has_area(),"old abilities removed")
	for i in 8:
		var rect=button("cancel_train"+str(i))
		check(visible(rect) and hud.hit(rect.get_center())=="cancel_train"+str(i),"cancel target "+str(i))
	app._act(hud.hit(button("cancel_train7").get_center()))
	check(team.train_queue.size()==6,"cancel pending order")
	app._act(hud.hit(button("cancel_train0").get_center()))
	check(team.trains.is_empty(),"cancel active order")
	var farm=g.economy.first(team,"farm")
	await select(farm,false)
	check(visible(label_box("粮食产出")) and not button("cancel_train0").has_area(),"farm replaces queue")
	var soldier=team.people.back()
	await select(soldier,true)
	check(not label_box("粮食产出").has_area() and visible(label_box("长枪兵")),"unit replaces farm")
	var landmark=g.construction.make(team,"human_ironworks",Vector2i(4,1),true)
	await select(landmark,false)
	check(visible(label_box("铁砧工坊")) and not label_box("长枪兵").has_area(),"landmark replaces unit")
	var headings=0
	for pair in hud.text_boxes:
		if pair[1].get_center().x>1024 and pair[1].get_center().y>545 and pair[1].get_center().y<580:headings+=1
	check(headings==1,"single detail heading")
	print("HUD ",size," headings=",headings," gauges=",gauges)

func run():
	app=Scene.instantiate()
	app.auto_check=true
	root.add_child(app)
	app.audio.on=false
	hud=app.ui
	hud.measure_layout=true
	for size in [Vector2i(1280,720),Vector2i(960,600)]:await inspect_size(size)
	print("HUD LAYOUT ",checks," checks, ",failures," failures")
	quit(int(failures>0))
