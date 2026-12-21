extends Node2D

const R = preload("res://game/rules.gd")
const MatchState = preload("res://game/match.gd")
const Content = preload("res://game/content_registry.gd")

const Room = preload("res://game/room.gd")
var lan=Room.new()
var connected=false
var ip_input=""
var addresses=[]
var address_index=0
var net_error=""
var lag_warning=0.0

const MAP_FIT=0.246
var map_id:=0
var race_select:=0
var selection=[]
var groups={}
var choosing=false
var boxing=false
var box_from=Vector2.ZERO
var add_pick=false
var group_time=-1000
var group_key=-1
var context_ui=false
var command_expanded=false
var edge_scroll=true
var wall_dragging=false
var wall_from:=Vector2i.ZERO
var wall_to:=Vector2i.ZERO
const EDGE_SCROLL=24.0
var last_order=""
var hints_age=0.0
const START_CAM=Vector2(-840,552)
const START_ZOOM=0.585
const VIEW=Vector2(1280,720)
const FOOT=Vector2(0,36)
var world
var ui
var actors
var audio
var water
var cam:Camera2D
var overlay:CanvasLayer
var screen="title"
var modal=""
var menu_mode:=0
var mouse:=Vector2(-100,-100)
var placement=""
var site_issue=""
var flag_mode=false
var selected=null
var current_tab=1
var show_names=false
var show_info=true
var lens:=0.60
var zoom_goal:=0.60
var focus:=Vector2.ZERO
var focus_goal:=Vector2.ZERO
var follow=false
var pan=false
var mini_pan=false
var sea_time=0.0
var night_mix:=0.0
var after:=0.0
var accumulator=0.0
var error=""
var error_timer=0.0
var last_hover=""
var last_tile=Vector2i(100,100)
var last_kind=""
var last_scout=0
var camera_back=START_CAM
var zoom_back=START_ZOOM
var aim_tracking=false
var drag_start=Vector2.ZERO
var press_action=""
var stats=[false,false,false,false]
var pause_back=""
var new_match=false
var help_page=0
var auto_check=false
var tooltips=true
var last_menu=""

func _ready():
	map_id=0
	world=MatchState.new(0,0,map_id,race_select)
	lens=0.43 if map_id==0 else 0.60
	zoom_goal=lens
	audio=$Audio
	cam=$StrategyCamera
	cam.make_current()
	cam.position=focus
	cam.zoom=Vector2.ONE*lens
	water=$Archipelago/Tide
	actors=$Archipelago/Layers/Settlements
	$Archipelago.connect_layers(self)
	overlay=$Interface
	ui=$Interface/HUD
	ui.app=self
	if not OS.get_cmdline_args().has("--embed-parent-window"):
		DisplayServer.window_set_min_size(Vector2i(960,540))
	audio.track("harbour")
	_load_prefs()
	mouse=get_viewport().get_mouse_position()
	if not auto_check and OS.has_feature("editor") and $Archipelago.launch_mode>0:
		start($Archipelago.launch_mode-1)

func _load_prefs():
	if auto_check:return
	var cfg=ConfigFile.new()
	if cfg.load("user://last_tide.cfg")!=OK:return
	audio.on=cfg.get_value("audio","all",true)
	audio.music_on=cfg.get_value("audio","music",true)
	edge_scroll=cfg.get_value("hud","edge_scroll",true)
	show_info=cfg.get_value("hud","guide",true)
	tooltips=cfg.get_value("hud","tooltips",true)

func _preferences():
	var cfg=ConfigFile.new()
	cfg.set_value("audio","all",audio.on)
	cfg.set_value("audio","music",audio.music_on)
	cfg.set_value("hud","edge_scroll",edge_scroll)
	cfg.set_value("hud","guide",show_info)
	cfg.set_value("hud","tooltips",tooltips)
	if not auto_check:cfg.save("user://last_tide.cfg")

func _reset_flags():
	pan=false
	wall_dragging=false
	wall_from=Vector2i.ZERO
	wall_to=Vector2i.ZERO
	mini_pan=false
	placement=""
	flag_mode=false
	selected=null
	last_tile=Vector2i(100,100)
	last_kind=""
	last_hover=""
	site_issue=""
	error=""
	press_action=""
	follow=false
	modal=""
	after=0.0
	current_tab=1
	choosing=false
	boxing=false
	selection.clear()
	groups.clear()
	group_time=-1000
	group_key=-1
	context_ui=false
	command_expanded=false
	last_order=""
	hints_age=0.0
	last_scout=0
	night_mix=0.0
	aim_tracking=false
	accumulator=0.0
	stats=[false,false,false,false]
	show_names=false
	pause_back=""
	camera_back=START_CAM
	zoom_back=START_ZOOM

func start(variant:int,seed_num:=0,networked:=false,race_no:=-1):
	_reset_flags()
	map_id=0
	if race_no>=0:race_select=clampi(race_no,0,3)
	if networked:map_id=0
	world=MatchState.new(variant,seed_num,map_id,race_select)
	connected=networked
	lag_warning=0.0
	if connected:
		world.viewer=lan.slot
		world.humans=lan.mask
		if world.meadow:
			world.field.seen.fill(0)
			world.field.reveal(world.teams[world.viewer],false,-2)
		lan.status="playing"
	else:
		lan.close()
		$Archipelago.configure(world)
	camera_back=home_view()
	screen="battle"
	new_match=true
	if variant==2:
		_view(Vector2(0,80),0.58,true)
		show_names=false
		world.notice("终焉试炼 · 预判命中，抢下最后一击")
	else:
		_view(home_view(),START_ZOOM,true)
		world.notice(R.LORDS[world.viewer]+" · "+R.MAPS[map_id],world.viewer)
	world.intro=false
	$Archipelago.connect_layers(self)
	ui.reset()
	audio.fx("finish")

func title():
	lan.close()
	connected=false
	_reset_flags()
	# Every mode starts on the single supported land map.
	map_id=0
	world=MatchState.new(0,0,map_id,race_select)
	screen="title"
	_view(Vector2.ZERO,0.43,true)
	$Archipelago.connect_layers(self)
	ui.reset()

func mouse_world()->Vector2:
	return focus+(mouse-VIEW*0.5)/lens

func viewbox(extra:float)->Rect2:
	return Rect2(focus-VIEW*0.5/lens,VIEW/lens).grow(extra)

func build_tile()->Vector2i:
	var sz=R.area(placement)
	return Vector2i(((mouse_world()-world.bases[world.viewer])/64.0-Vector2(sz)*0.5).round())

func _view(p:Vector2,mag:float,snap=false):
	follow=false
	zoom_goal=clampf(mag,map_fit(),1.60)
	focus_goal=_bounds(p,zoom_goal)
	if snap:
		focus=focus_goal
		lens=zoom_goal

func map_fit()->float:
	return 0.057 if world.meadow else MAP_FIT

func _bounds(p:Vector2,z:float)->Vector2:
	if world.meadow:
		var lim=Vector2(maxf(0,4260-640/z),maxf(0,4450-360/z))
		if z<0.09:lim.y=maxf(620,lim.y)
		return p.clamp(-lim,lim)
	var mx=Vector2(maxf(0.0,2260-640/z),maxf(0.0,1670-360/z))
	return p.clamp(-mx,mx)

func _zoom(scale_by:float):
	if screen!="battle" or modal!="":return
	if ui.blocked(mouse):return
	var z=clampf(zoom_goal*scale_by,map_fit(),1.6)
	var anchor=focus_goal+(mouse-VIEW*0.5)/zoom_goal
	_view(anchor-(mouse-VIEW*0.5)/z,z)

func _process(dt):
	dt=minf(dt,0.20)
	_poll_lan(dt)
	error_timer=maxf(0.0,error_timer-dt)
	if error_timer<=0:error=""
	if screen=="title":
		sea_time+=dt
		focus_goal=Vector2(16.0*sin(sea_time*0.12),8.0*cos(sea_time*0.18))
		if modal=="":audio.track("harbour")
	elif screen=="battle" and (modal=="" or connected):
		sea_time+=dt
		var v=Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		v+=Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))
		if edge_scroll and not pan and not mini_pan and not choosing and placement=="" and not flag_mode and Rect2(Vector2.ZERO,VIEW).has_point(mouse) and not ui.blocked(mouse) and get_window().has_focus():
			var edge=Vector2.ZERO
			if mouse.x<EDGE_SCROLL:edge.x=-pow((EDGE_SCROLL-mouse.x)/EDGE_SCROLL,0.72)
			elif mouse.x>VIEW.x-EDGE_SCROLL:edge.x=pow((mouse.x-(VIEW.x-EDGE_SCROLL))/EDGE_SCROLL,0.72)
			if mouse.y<EDGE_SCROLL:edge.y=-pow((EDGE_SCROLL-mouse.y)/EDGE_SCROLL,0.72)
			elif mouse.y>VIEW.y-EDGE_SCROLL:edge.y=pow((mouse.y-(VIEW.y-EDGE_SCROLL))/EDGE_SCROLL,0.72)
			v+=edge
		if v!=Vector2.ZERO and modal=="":
			var new_zoom=zoom_goal
			_view(focus_goal+v.limit_length()*dt*805.0/new_zoom,new_zoom)
		if connected and not lan.host:
			var previous=world.turn
			lan.advance(world)
			lag_warning=lag_warning+dt if previous==world.turn else 0.0
		else:
			accumulator+=dt
			while accumulator>=R.STEP and world.winner<0:
				if connected:lan.advance(world)
				else:world.step()
				accumulator-=R.STEP
		if world.complaints.size()>0:
			problem(world.complaints[-1])
			world.complaints.clear()
		var target=clampf((fmod(world.elapsed,125.0)-85.0)/7.0,0.0,1.0)*clampf((125-fmod(world.elapsed,125))/7.0,0.0,1.0)
		night_mix=lerpf(night_mix,target,dt*3.0)
		if world.phase==3 and not aim_tracking:
			aim_tracking=true
			if world.mode!=2:
				world.notice("终焉 · 巨兽血量低于 10%，关注命中顺序",1)
				if selection.is_empty() and placement=="" and not flag_mode and not pan:_view(Vector2(0,84),0.57)
		audio.track("last_wave" if world.phase>=2 else "harbour")
		_prune_selection()
		hints_age+=dt
		if world.winner>=0:
			screen="finish"
			modal=""
			ui.reset()
			placement=""
			flag_mode=false
			_view(Vector2.ZERO,1.13)
			pan=false
	elif screen=="finish":
		after+=dt
		sea_time+=dt
		world.shake=maxf(0.0,world.shake-dt)
		if after>1.65:
			if connected:lan.close()
			screen="result"
			ui.reset()
	var k=1.0-exp(-dt*12.0)
	focus=focus.lerp(focus_goal,k)
	lens=lerpf(lens,zoom_goal,k)
	if absf(lens-zoom_goal)<0.0007:lens=zoom_goal
	var nudge=Vector2.ZERO
	if world.shake>0.0 and modal=="" and screen!="title":
		nudge=Vector2(sin(sea_time*80.0),sin(sea_time*63.0))*world.shake*12
	cam.position=(focus+nudge).round()
	cam.zoom=Vector2.ONE*lens
	if placement!="":
		var tile=build_tile()
		if placement=="wall" and wall_dragging:
			var tiles=wall_preview_tiles()
			if tiles.size()>0:site_issue=world.check_wall(world.teams[world.viewer],tiles)
		elif tile!=last_tile or placement!=last_kind or world.turn%10==0:
			last_tile=tile
			last_kind=placement
			site_issue=world.check_site(world.teams[world.viewer],placement,tile)
	for sound in world.sounds:audio.fx(sound)
	world.sounds.clear()
	if not audio.on or not audio.music_on:audio.track("")
	ui.queue_redraw()
	if ui.hit(mouse)!="":Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
	elif pan:Input.set_default_cursor_shape(Input.CURSOR_DRAG)
	elif placement!="" or flag_mode:Input.set_default_cursor_shape(Input.CURSOR_CROSS)
	else:Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func problem(txt:String):
	error=txt
	error_timer=2.5
	audio.fx("error")

func cancel():
	placement=""
	wall_dragging=false
	site_issue=""
	flag_mode=false
	last_tile=Vector2i(100,100)

func wall_preview_tiles()->Array:
	if placement!="wall":return [build_tile()]
	var a=wall_from
	var b=wall_to if wall_dragging else a
	var delta=b-a
	if absi(delta.x)>=absi(delta.y):b=Vector2i(b.x,a.y)
	else:b=Vector2i(a.x,b.y)
	var out=[]
	var step=Vector2i(signi(b.x-a.x),signi(b.y-a.y))
	var p=a
	out.append(p)
	while p!=b:
		p+=step
		out.append(p)
	return out

func _finish_wall_drag():
	var tiles=wall_preview_tiles()
	wall_dragging=false
	if tiles.is_empty():return
	var bits=PackedStringArray(["wall"])
	for c in [wall_from,wall_to]:
		bits.append(str(c.x))
		bits.append(str(c.y))
	var err=_order("~".join(bits))
	if err!="":problem(err)
	elif not Input.is_key_pressed(KEY_SHIFT):cancel()
	else:
		last_tile=Vector2i(100,100)
		wall_from=wall_to

func _dialog(s:String):
	modal=s
	choosing=false
	boxing=false
	pan=false
	mini_pan=false
	error=""
	ui.reset()
	audio.fx("select")

func _close():
	if modal in ["lan","lobby"]:
		lan.close()
		net_error=""
		_dialog("")
		return
	if modal in ["help","credits","settings","confirm"]:
		var ret=pause_back
		pause_back=""
		_dialog(ret)
	else:_dialog("")

func _button(code:String):
	if code.is_empty() or code.begins_with("res"):return
	if code=="worker_auto_toggle":
		if world!=null and world.viewer>=0:
			var policy_team=world.teams[world.viewer]
			if policy_team.race in [0,2]:
				policy_team.worker_auto=not policy_team.worker_auto
				world.notice("自动劳动力"+("已开启" if policy_team.worker_auto else "已关闭"),world.viewer)
		return
	if code=="focus_next":
		if world!=null and world.viewer>=0:
			var focus_team=world.teams[world.viewer]
			if focus_team.race in [0,2]:
				var focuses=["balanced","gold","wood","ore","food"]
				var at=focuses.find(str(focus_team.labor_focus))
				focus_team.labor_focus=focuses[(at+1)%focuses.size()]
				world.notice("劳动力焦点 · "+focus_team.labor_focus,world.viewer)
		return
	if code=="menu_start":
		screen="mode_select"
		modal=""
		ui.reset()
		audio.fx("select")
		return
	if code=="menu_back":
		title()
		return
	if code.begins_with("mode") and code.length()>4:
		menu_mode=clampi(int(code.right(1)),0,2)
		map_id=0
		world=MatchState.new(0,0,map_id,race_select)
		screen="setup"
		modal=""
		_view(Vector2.ZERO,0.43,true)
		ui.reset()
		audio.fx("select")
		return
	if code=="setup_back":
		screen="mode_select"
		ui.reset()
		return
	if code=="setup_start":
		start(menu_mode,0,false,race_select)
		return
	if code.begins_with("site"):
		var i=int(code.substr(4))
		if i<world.posts.size():_view(world.posts[i].p+FOOT,0.65)
		return
	if code.begins_with("race"):
		race_select=clampi(int(code.right(1)),0,3)
		if screen=="setup":
			world=MatchState.new(0,0,map_id,race_select)
			ui.reset()
		else:
			title()
		return
	if code.begins_with("lan"):
		_lan_ui(code)
		return
	if code=="map":
		if screen=="battle":
			mini_pan=true
			_view(ui.map_point(mouse),maxf(0.52,zoom_goal),true)
		return
	if code.begins_with("start"):
		start(int(code.right(1)))
		return
	if code=="again":
		start(world.mode)
		return
	if code=="title":
		if screen=="battle":
			pause_back="pause"
			_dialog("confirm")
		else:title()
		return
	if code=="leave":
		title()
		return
	if code=="exit":
		get_tree().quit()
		return
	if code=="close":
		if modal=="confirm":pause_back=""
		_close()
		return
	if code=="pause":
		_dialog("pause" if modal=="" else "")
		return
	if code in ["help","credits","settings"]:
		pause_back=modal
		help_page=0
		_dialog(code)
		return
	if code.begins_with("guide"):
		help_page=int(code.right(1))
		return
	if code in ["mute","music","guidance","edge","hints"]:
		if code=="mute":audio.toggle()
		if code=="music":audio.music_on=not audio.music_on
		if code=="guidance":show_info=not show_info
		if code=="edge":edge_scroll=not edge_scroll
		if code=="hints":tooltips=not tooltips
		_preferences()
		return
	if code=="fullscreen":
		if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if modal!="" or screen!="battle":return
	var t=world.teams[world.viewer]
	match code:
		"home":
			_view(home_view(),START_ZOOM,true)
		"lord":
			_choose([t.lord],false,false)
			_view(t.lord.p-Vector2(0,-40),1.04)
			follow=true
		"center":_view(Vector2(0,86),0.56 if world.meadow else 0.90)
		"less","more":
			_order("party",-1 if code=="less" else 1)
			audio.fx("select")
		"cancel":cancel()
		"deselect":_clear_selection()
		"troops":_choose(world.troops.troops_of(t),false,false)
		"halt":_squad("hold")
		"to_boss":_squad("boss")
		"muster":flag_mode=true
		"focus_group":_focus_selected()
		"context":context_ui=true
		"next_post":_focus_post()
		"named":show_names=not show_names
		_:
			if code.begins_with("tab"):
				cancel()
				context_ui=false
				command_expanded=true
				current_tab=int(code.right(1))
				audio.fx("select")
			elif code.begins_with("stance"):_squad("stance",int(code.right(1)))
			elif code.begins_with("portrait"):
				var id=int(code.substr(8))
				var v=world.lookup.get(id)
				if v!=null:_choose([v],Input.is_key_pressed(KEY_SHIFT),true)
			elif code.begins_with("group"):_group(int(code.right(1)),false)
			elif code.begins_with("team"):
				var id=int(code.right(1))
				_view(world.bases[id]+Vector2(0,51),START_ZOOM)
			else:_act(code)

func _act(k:String):
	# Wall and gate actions are retired from the player command surface.  The
	# MatchState methods remain for compatibility tests and old replays, while
	# input or stale UI packets cannot reopen the removed workflow.
	if k in ["wall","gate","gate_toggle","gate_auto"]:
		cancel()
		return
	var t=world.teams[world.viewer]
	if k=="gate":
		if selected==null or selected.kind!="wall" or selected.team!=world.viewer:
			problem("先选中己方城墙")
			return
		var gate_err=world.make_gate(t,selected)
		if gate_err!="":problem(gate_err)
		else:world.notice("城墙已改为城门",world.viewer)
		return
	if k=="gate_toggle":
		if selected==null or selected.kind!="wall" or not selected.get("gate",false) or selected.team!=world.viewer:
			problem("先选中己方城门")
			return
		world.toggle_gate(t,selected)
		return
	if k=="gate_auto":
		if selected==null or selected.kind!="wall" or not selected.get("gate",false) or selected.team!=world.viewer:
			problem("先选中己方城门")
			return
		world.toggle_gate_auto(t,selected)
		return
	if k.begins_with("hero"):
		var slot=int(k.right(1))
		var hero_err=world.hero_cast(t,slot)
		if hero_err!="":problem(hero_err)
		return
	if k.begins_with("lord_item"):
		return
	if k.begins_with("cancel_train"):
		var cancel_err=_order("cancel_train",int(k.right(11)))
		if cancel_err!="":problem(cancel_err)
		return
	if k==placement or (flag_mode and k=="rally"):
		cancel()
		return
	cancel()
	var err=world.can(t,k)
	if err!="":
		problem(err)
		return
	if k in R.DECK[0]+R.DECK[1] or k=="outpost" or k in R.ALL_LANDMARK_KEYS:
		placement=k
		_clear_selection()
		if lens<0.30:_view(focus,START_ZOOM)
		if not world.meadow and not viewbox(-70.0).has_point(t.base):_view(home_view(),START_ZOOM)
		audio.fx("select")
		return
	if k=="rally":
		flag_mode=true
		if not viewbox(-70.0).has_point(t.base):_view(home_view(),START_ZOOM)
		audio.fx("select")
		return
	err=_order(k)
	if err!="":problem(err)
	elif k in R.TROOPS:
		world.notice("兵营开始训练"+R.NAME[k],world.viewer)
	elif k in ["thunder","meteor"]:
		stats[3]=true
		if not Rect2(215,188,830,300).has_point(VIEW/2-focus_goal*zoom_goal):_view(Vector2(-386,156),0.54)
	elif k in R.SKILLS or k=="crown":
		world.notice(R.NAME[k]+"已升级",world.viewer)

func _click_world():
	var m=mouse_world()
	var t=world.teams[world.viewer]
	if placement!="":
		if placement=="wall" and wall_dragging:
			_finish_wall_drag()
			return
		var tile=build_tile()
		var err=world.check_site(t,placement,tile)
		if err=="":err=_order(placement,tile.x,tile.y)
		if err!="":
			problem(err)
			return
		stats[1]=true
		error=""
		if not Input.is_key_pressed(KEY_SHIFT):cancel()
		else:last_tile=Vector2i(100,100)
		return
	if flag_mode:
		var err=_order("rally",roundi(m.x),roundi(m.y))
		if err!="":problem(err)
		else:cancel()
		return
	if world.meadow and lens<0.18:
		var nearest=world.field.closest_post(m,310)
		_view(nearest.p+FOOT if nearest!=null else m,START_ZOOM)
		return
	var found=_object_at(m)
	# Neutral guardians are combat entities attached to an interest point.  A
	# click on their silhouette should select the point itself so the HUD never
	# treats the internal `guardian` kind as a normal selectable object.
	if found!=null and found.get("guardian",false):
		var guardian_post=null
		var guardian_post_id=int(found.get("post_id",0))
		for candidate in world.posts:
			if int(candidate.get("id",0))==guardian_post_id:
				guardian_post=candidate
				break
		if guardian_post!=null:found=guardian_post
	# Retired wall entities stay in the simulation compatibility layer, but can
	# no longer become a visible or interactive player selection.
	if found!=null and found.kind=="wall":
		_clear_selection()
		return
	if found!=null and found.get("team",-1)==world.viewer and found.has("cmd") and world.troops.can_select(found):
		var list=[found]
		_choose(list,add_pick,true)
		return
	if not add_pick:_clear_selection()
	if found!=null:
		selected=found
		context_ui=true
		audio.fx("select")
		if found.kind=="hall" and found.team==world.viewer:current_tab=3
		elif found.kind=="camp" and found.team==world.viewer:current_tab=2
	else:
		# Clicking open terrain closes the category tray and returns the compact
		# command strip shown before a building, troop, or technology category is
		# opened. World orders still work through right-click and drag selection.
		command_expanded=false
		context_ui=false
		if m.length()<175:_button("center")
		elif lens<0.25:_view(m,START_ZOOM)

func _object_at(m:Vector2,orders:=false):
	var radius=clampf(18/lens,31.0,100.0)
	var closest=null
	var distance=INF
	for t in world.teams:
		for u in t.people:
			if u.away or u.safe or u.hp<=0:continue
			if t.id!=world.viewer and not world.vision(u.p):continue
			if orders and (u.kind=="worker" or selection.has(u.id)):continue
			var d=m.distance_to(u.p-Vector2(0,25))
			if d<=radius+(14 if u.kind=="lord" else 0) and d+(24 if u.kind=="worker" else 0)<distance:
				closest=u
				distance=d+(24 if u.kind=="worker" else 0)
	for mob in world.monsters:
		var d=m.distance_to(mob.p-Vector2(0,27))
		if d<=maxf(48,radius) and d<distance and world.vision(mob.p):
			distance=d
			closest=mob
	if closest!=null:return closest
	for w in world.teams[world.viewer].wanderers:
		if m.distance_to(w.p-Vector2(0,32))<maxf(43,radius):return w
	if world.meadow:
		var point=world.field.closest_post(m+Vector2(0,32),150 if lens>0.23 else 217)
		if point!=null:return point
		if lens>0.23:
			var badge=world.field.closest_post(m+Vector2(0,178),maxf(60,72/lens))
			if badge!=null:return badge
	for t in world.teams:
		if t.id!=world.viewer and not world.vision(m):continue
		var b=t.occupied.get(world.cell(t.id,m))
		if b and b.has("build"):return b
		for site in t.buildings:
			if absf(site.p.x-m.x)<R.area(site.kind).x*30 and m.y<site.p.y and m.y>site.p.y-92:return site
	return null

func _clear_selection():
	selected=null
	selection.clear()
	context_ui=false

func _prune_selection():
	var old=selection.size()
	for id in selection.duplicate():
		var obj=world.lookup.get(id)
		if obj==null or not world.troops.can_select(obj):selection.erase(id)
	if old>0 and selection.size()!=old:
		selected=world.lookup.get(selection[0]) if selection.size()>0 else null
		if selection.is_empty():context_ui=false
	if selected==null:return
	if selected.has("hp") and selected.hp<=0:_clear_selection()
	elif selected!=null and selected.kind=="wanderer" and not world.teams[world.viewer].wanderers.has(selected):_clear_selection()
	elif selected!=null and selected.team!=world.viewer and not selected.has("poi") and not world.vision(selected.p):_clear_selection()

func _choose(units:Array,add:bool,toggle:bool):
	cancel()
	if not add:_clear_selection()
	for u in units:
		if not world.troops.can_select(u) or u.team!=world.viewer:continue
		if selection.has(u.id):
			if toggle:selection.erase(u.id)
		elif selection.size()<64:selection.append(u.id)
	if selection.is_empty():
		_clear_selection()
		return
	selected=world.lookup.get(selection[0])
	context_ui=true
	audio.fx("select")

func _box_select():
	var box=Rect2(box_from,mouse_world()-box_from).abs().grow(4/maxf(0.18,lens))
	var units=[]
	for u in world.teams[world.viewer].people:
		if world.troops.can_select(u) and (box.has_point(u.p-Vector2(0,23)) or box.has_point(u.p)):units.append(u)
	_choose(units,add_pick,false)

func _squad(op:String,x:int=0,y:int=0)->String:
	var ids=selection
	if op=="rallycamp" and selected!=null and selected.kind=="camp":ids=[selected.id]
	if ids.is_empty():
		problem("先框选军队或领主")
		return "未选择"
	var args=PackedStringArray([op])
	for id in ids:args.append(str(id))
	var error_text=_order("~".join(args),x,y)
	if error_text!="":problem(error_text)
	else:
		last_order=op
		if op=="boss":stats[2]=true
	return error_text

func _context(p:Vector2,from_map:=false):
	var actor=world.teams[world.viewer]
	if selected!=null and selected.team==world.viewer and selected.kind=="camp" and selection.is_empty():
		_squad("rallycamp",roundi(p.x),roundi(p.y))
		return
	var nearby=_object_at(p,true)
	if (from_map or lens<0.2) and world.meadow:
		var s=world.field.closest_post(p,310)
		if s!=null:nearby=s
	if selection.is_empty():
		if nearby!=null and nearby.kind=="wanderer":
			var err=_order("recruit",nearby.id)
			if err!="":problem(err)
		elif nearby!=null and nearby.has("poi"):
			selected=nearby
			context_ui=true
			problem("选择士兵后点击据点执行占领")
		else:problem("先框选士兵或领主")
		return
	if p.length()<(415 if from_map else 180):
		_button("to_boss")
	elif nearby!=null and nearby.has("poi"):
		if not _has_soldier():
			problem("需要至少一名士兵占领")
			return
		_squad("capture",nearby.id)
	elif nearby!=null and nearby.has("hp") and nearby.team!=world.viewer and nearby.kind!="worker":
		_squad("attack",nearby.id)
	elif nearby!=null and nearby.has("cmd") and nearby.team==world.viewer:_squad("follow",nearby.id)
	else:_squad("march",roundi(p.x),roundi(p.y))

func _has_soldier()->bool:
	for id in selection:
		var u=world.lookup.get(id)
		if u!=null and u.kind in R.TROOPS:return true
	return false

func _focus_selected():
	var p=Vector2.ZERO
	var n=0
	for id in selection:
		var u=world.lookup.get(id)
		if u!=null:
			p+=u.p
			n+=1
	if n>0:_view(p/n+FOOT,maxf(lens,0.65))
	elif selected!=null:_view(selected.p,maxf(lens,0.65))

func _closest_objective():
	if not world.meadow:return null
	var best=INF
	var dest=null
	var origin=selected.p if selected!=null else world.bases[world.viewer]
	for s in world.posts:
		if s.team==world.viewer:continue
		var d=s.p.distance_to(origin)
		if d<best:
			best=d
			dest=s
	return dest

func _focus_post():
	var dest=_closest_objective()
	if dest!=null:_view(dest.p+FOOT,0.64)
	else:problem("已控制所有据点")

func _group(n:int,save:bool):
	if save:
		if selection.is_empty():
			groups.erase(n)
		else:
			groups[n]=selection.duplicate()
			world.notice("编组 %d · %d 人"%[n,selection.size()],world.viewer)
		return
	if not groups.has(n):
		problem("框选部队后按 Ctrl + %d 保存编组"%n)
		return
	var list=[]
	for id in groups[n]:
		var u=world.lookup.get(id)
		if u!=null:list.append(u)
	_choose(list,false,false)
	var now=Time.get_ticks_msec()
	if group_key==n and now-group_time<440:_focus_selected()
	group_key=n
	group_time=now

func _input(event:InputEvent):
	if ui==null:return
	if event is InputEventMouse:
		mouse=event.position
		if event is InputEventMouseMotion:
			if pan:_view(focus_goal-event.relative/lens,lens,true)
			if mini_pan:_view(ui.map_point(mouse),maxf(0.52,zoom_goal),true)
			if wall_dragging:
				wall_to=build_tile()
				return
			if choosing and mouse.distance_to(drag_start)>=6:boxing=true
			return
		if not event is InputEventMouseButton:return
		var code:String=ui.hit(mouse)
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				drag_start=mouse
				press_action=code
				add_pick=event.shift_pressed
				if code=="map":_button(code)
				if screen=="battle" and modal=="" and placement=="wall" and not ui.blocked(mouse):
					wall_dragging=true
					wall_from=build_tile()
					wall_to=wall_from
					return
				if screen=="battle" and modal=="" and not ui.blocked(mouse) and placement=="" and not flag_mode:
					choosing=true
					box_from=mouse_world()
			else:
				mini_pan=false
				if placement=="wall" and wall_dragging:
					_finish_wall_drag()
					press_action=""
					return
				if choosing and (boxing or mouse.distance_to(drag_start)>=6):
					_box_select()
				elif code!="map" and press_action==code and mouse.distance_to(drag_start)<14:
					if code!="":_button(code)
					elif screen=="battle" and modal=="" and not ui.blocked(mouse):_click_world()
				choosing=false
				boxing=false
				press_action=""
			return
		if not event.pressed:
			if event.button_index==MOUSE_BUTTON_MIDDLE:pan=false
			return
		if modal!="":
			if event.button_index==MOUSE_BUTTON_RIGHT:_close()
			return
		if screen!="battle":return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:_zoom(1.16)
			MOUSE_BUTTON_WHEEL_DOWN:_zoom(1.0/1.16)
			MOUSE_BUTTON_MIDDLE:pan=true
			MOUSE_BUTTON_RIGHT:
				if placement!="" or flag_mode:cancel()
				elif code=="map":_context(ui.map_point(mouse),true)
				elif code=="next_post" and world.meadow:
					var site=_closest_objective()
					if site!=null:_context(site.p,true)
					else:problem("已控制所有据点")
				elif code.begins_with("site") and world.meadow:_context(world.posts[int(code.substr(4))].p,true)
				elif not ui.blocked(mouse):_context(mouse_world())
		return
	if not event is InputEventKey or not event.pressed or event.echo:return
	var key=event.keycode
	if key==KEY_F11:
		_button("fullscreen")
		return
	if key==KEY_M:
		_button("mute")
		return
	if key==KEY_ESCAPE:
		if modal!="":_close()
		elif placement!="" or flag_mode:cancel()
		elif selected!=null:_clear_selection()
		elif screen=="battle":_dialog("pause")
		elif screen=="result":title()
		return
	if modal!="":
		if modal=="lan" and lan.status=="offline":_type_ip(event)
		elif key==KEY_P and modal=="pause":_close()
		elif key==KEY_F1 and modal=="help":_close()
		return
	if key==KEY_F1:
		_button("help")
		return
	if screen=="title":
		if key in [KEY_ENTER,KEY_KP_ENTER]:_button("menu_start")
		elif key==KEY_J:_button("lan")
		return
	if screen=="mode_select":
		if key==KEY_ESCAPE:_button("menu_back")
		elif key in [KEY_1,KEY_2,KEY_3]:_button("mode"+str(key-KEY_1))
		return
	if screen=="setup":
		if key==KEY_ESCAPE:_button("setup_back")
		elif key in [KEY_ENTER,KEY_KP_ENTER]:_button("setup_start")
		elif key>=KEY_1 and key<=KEY_4:_button("race"+str(key-KEY_1))
		return
	if screen=="result" and key==KEY_ENTER:
		_button("again")
		return
	if screen!="battle":return
	if key>=KEY_0 and key<=KEY_9:
		if event.alt_pressed and key>=KEY_1 and key<=KEY_8:_act(card(current_tab,key-KEY_1))
		else:_group(key-KEY_0,event.ctrl_pressed)
	elif key>=KEY_F2 and key<=KEY_F5:_button("tab"+str(key-KEY_F2))
	else:
		match key:
			KEY_SPACE,KEY_HOME:_button("home")
			KEY_P:_button("pause")
			KEY_B:_button("tab0")
			KEY_T:_button("tab1")
			KEY_G:_button("tab2")
			KEY_C:_button("center")
			KEY_Q:_act("thunder")
			KEY_R:_act("meteor")
			KEY_X:_act("verdict")
			KEY_K:_button("tab3")
			KEY_L:_button("tab4")
			KEY_N:_button("named")

func card(section:int,i:int)->String:
	if section==4:
		if world==null:return ""
		var landmark_keys:Array=R.RACE_LANDMARK_KEYS[world.teams[world.viewer].race]
		return landmark_keys[i] if i>=0 and i<landmark_keys.size() else ""
	if section==3 and world!=null:
		var tech_cards=["human_engineering","human_military_discipline","human_royalty","human_engineering","human_military_discipline","human_royalty","human_engineering","human_military_discipline","human_royalty","final_verdict"] if world.teams[world.viewer].race==0 else ["wealth","navy","arcana","final_verdict"]
		return tech_cards[i] if i>=0 and i<tech_cards.size() else ""
	if section<0 or section>=R.DECK.size() or i<0 or i>=R.DECK[section].size():return ""
	if section==2 and world!=null:
		var roster:Array=Content.RACES[world.teams[world.viewer].race].roster
		return str(roster[i]) if i>=0 and i<roster.size() else ""
	var k=R.DECK[section][i]
	return k

func card_count(section:int)->int:
	if section==4:
		return R.RACE_LANDMARK_KEYS[world.teams[world.viewer].race].size() if world!=null else 0
	if section<0 or section>=R.DECK.size():return 0
	if section==2 and world!=null:return Content.RACES[world.teams[world.viewer].race].roster.size()
	if section==3 and world!=null:return 10 if world.teams[world.viewer].race==0 else 4
	return R.DECK[section].size()

func card_label(section:int,i:int,k:String)->String:
	if section==4 and k in R.ALL_LANDMARK_KEYS:
		var landmark=Content.get_landmark_def(k)
		return str(landmark.name) if landmark!=null else k
	if section==3 and world!=null:
		var names={"human_engineering":"工程","human_military_discipline":"军纪","human_royalty":"王室","wealth":"商贸学","navy":"军备","arcana":"奥术","final_verdict":"终潮裁决"}
		if k=="final_verdict":return "终潮裁决"
		var level=int(i/3)+1 if world.teams[world.viewer].race==0 else 1
		return str(names.get(k,k))+" · "+["I","II","III"][clampi(level-1,0,2)]
	if section>=0 and section<R.DECK_LABELS.size() and i>=0 and i<R.DECK_LABELS[section].size():
		if section==2 and world!=null and world.viewer>=0:
			var definition=Content.get_unit_def(k)
			if definition!=null:return str(definition.name)
			# Legacy races expose only their six defined mechanisms.
			if i<R.RACE_UNITS[world.teams[world.viewer].race].size():return R.RACE_UNITS[world.teams[world.viewer].race][i]
		return R.DECK_LABELS[section][i]
		return R.DECK_LABELS[section][i]
	return R.NAME.get(k,k)


func home_view()->Vector2:
	return world.bases[world.viewer]+Vector2(24*R.SIDES[world.viewer],40 if world.viewer<2 else 74)

func foes()->Array:
	var ids=[0,1,2,3]
	ids.erase(world.viewer)
	return ids

func _order(k:String,x:int=0,y:int=0)->String:
	if connected:
		lan.issue(k,x,y)
		return ""
	return world.apply_order(world.viewer,k,x,y)

func _poll_lan(dt:float):
	if lan.status=="offline" and lan.problem=="":return
	lan.poll(dt)
	if lan.status=="starting":
		start(lan.mode,lan.seed_value,true,lan.race_select)
	elif lan.status=="lobby" and modal!="lobby":
		_dialog("lobby")
	elif lan.problem!="":
		var issue=lan.problem
		lan.problem=""
		if screen in ["result","finish"]:return
		if connected:title()
		_dialog("lan")
		net_error=issue

func _lan_ui(code:String):
	net_error=""
	match code:
		"lan":
			lan.close()
			addresses=Room.addresses()
			address_index=0
			lan.mode_selected=0
			lan.map_id=map_id
			ip_input=""
			_dialog("lan")
		"lan_address":
			if addresses.size()>0:address_index=(address_index+1)%addresses.size()
		"lan_create":
			if addresses.size()>0 and lan.create(addresses[address_index]):_dialog("lobby")
		"lan_join":
			lan.join(ip_input)
		"lan_cancel":
			lan.close()
			_dialog("lan")
		"lan_play":
			lan.race_select=race_select
			lan.begin(lan.mode_selected)
		"lan_clear":ip_input=""
		_:
			if code.begins_with("lan_mode"):lan.select_mode(int(code.right(1)))

func _type_ip(event:InputEventKey):
	var code=event.keycode
	if code in [KEY_ENTER,KEY_KP_ENTER]:_lan_ui("lan_join")
	elif code==KEY_BACKSPACE:ip_input=ip_input.left(maxi(0,ip_input.length()-1))
	elif code==KEY_DELETE:ip_input=""
	elif event.ctrl_pressed and code==KEY_V:
		var entry=DisplayServer.clipboard_get().strip_edges()
		if Room.private_ip(entry):ip_input=entry
	elif ip_input.length()<15:
		if code>=KEY_0 and code<=KEY_9:ip_input+=str(code-KEY_0)
		elif code>=KEY_KP_0 and code<=KEY_KP_9:ip_input+=str(code-KEY_KP_0)
		elif code in [KEY_PERIOD,KEY_KP_PERIOD]:ip_input+="."

func _exit_tree():
	lan.close()
