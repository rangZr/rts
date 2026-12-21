@tool
class_name MatchState
extends RefCounted
const Model=preload("res://game/domain/model/types.gd")
## Pure simulation. No scene-tree time or renderer callbacks decide damage.
const R = preload("res://game/rules.gd")
const CENTER = Vector2(0,-34)
var economy=preload("res://game/domain/systems/economy_system.gd").new(self)
var production=preload("res://game/domain/systems/production_system.gd").new(self)
var construction=preload("res://game/domain/systems/construction_system.gd").new(self)
var combat=preload("res://game/domain/systems/combat_system.gd").new(self)
var movement=preload("res://game/domain/systems/movement_system.gd").new(self)
var ability=preload("res://game/domain/systems/ability_system.gd").new(self)
var objective=preload("res://game/domain/systems/objective_system.gd").new(self)
var visibility=preload("res://game/domain/systems/visibility_system.gd").new(self)
var wave=preload("res://game/domain/systems/wave_system.gd").new(self)
var ai=preload("res://game/domain/systems/ai_system.gd").new(self)
var setup=preload("res://game/domain/systems/setup_system.gd").new(self)
var spawn=preload("res://game/domain/systems/spawn_system.gd").new(self)
var turn_cycle=preload("res://game/domain/systems/turn_cycle_system.gd").new(self)
var orders=preload("res://game/domain/systems/orders_system.gd").new(self)
var mode:=0
var meadow:=true
var field
var lookup={}
var posts=[]
var bases=[]
var occupied_all={}
var map_index:=0
var seed_value:=0
var player_race:=0
var rng:=RandomNumberGenerator.new()
var teams:Array[Model.Team]=[]
var shots:Array[Model.Projectile]=[]
var monsters:Array[Model.Monster]=[]
var effects:Array[Model.Event]=[]
var logbook:Array[Model.Event]=[]
var notices:Array[Model.Event]=[]
var sounds:Array=[]
var elapsed:=0.0
var turn:=0
var phase:=0
var winner:=-1
var lethal:String=""
var boss:=0
var full:=0
var opening_hp:=0
var next_wave:=24.0
var next_arm:=32.0
var next_weather:=48.0
var wave_index:=0
var shake:=0.0
var red_flash:=0.0
var enrage_until:=-1.0
var storm:=Vector2.ZERO
var storm_time:=0.0
var viewer:=0
var humans:=1
var riding:=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]
var complaints:Array=[]
var serial:=0
var priority:Array=[]
var intro:=true

func _init(variant:=0, fixed_seed:=0,map_no:=0,race_no:=0):
	setup.initialize(variant,fixed_seed,map_no,race_no)

func spot(i:int,c:Vector2i,shape:=Vector2i.ONE)->Vector2:
	return bases[i]+Vector2(c*64)+Vector2(shape)*32

func cell(i:int,p:Vector2)->Vector2i:
	return Vector2i(((p-bases[i])/64.0).floor())

func absolute(i:int,c:Vector2i)->Vector2i:
	return c+Vector2i(bases[i]/64.0)

func ground(i:int,c:Vector2i)->bool:
	return field.land(absolute(i,c)) if meadow else R.ground(c)

func vision(p:Vector2)->bool:
	return not meadow or field.fog.visible(p)

func new_id()->int:
	serial+=1
	return serial

func emit(k:String,p:Vector2,life:=0.65,txt:="",team:=-1,end:=Vector2.ZERO):
	var fx:=Model.Event.new()
	fx.kind=k
	fx.p=p
	fx.age=0.0
	fx.life=life
	fx.text=txt
	fx.team=team
	fx.end=end
	effects.append(fx)

func notice(txt:String,team:=-1):
	var message:=Model.Event.new()
	message.text=txt
	message.age=0.0
	message.team=team
	notices.push_front(message)
	if notices.size()>4:notices.pop_back()

func audio(k:String):
	if not sounds.has(k):sounds.append(k)

func step():
	if winner>=0:return
	turn+=1
	elapsed=turn*R.STEP
	shake=maxf(0,shake-R.STEP)
	red_flash=maxf(0,red_flash-R.STEP)
	for o in effects.duplicate():
		o.age+=R.STEP
		if o.age>=o.life:effects.erase(o)
	for n in notices.duplicate():
		n.age+=R.STEP
		if n.age>=4.0:notices.erase(n)
	if turn==[4560,23000,1120][mode]:notice("潮势加剧 · 四岛守军齐射逐渐增强")
	objective.objectives(R.STEP)
	wave.riptide()
	if turn%2==0:movement.space_out()
	visibility.refresh()
	wave.waves(R.STEP)
	if turn%4==1:combat.refresh_buckets()
	for t in teams:turn_cycle.kingdom(t,R.STEP)
	combat.projectiles(R.STEP)

func is_player(i:int)->bool:
	return (humans & (1<<i))!=0

func apply_command(order):
	return orders.execute(order)

func update_humans(mask:int):
	if humans!=mask:
		for i in 4:
			if is_player(i) and not mask&(1<<i):
				riding[i]=Vector2.ZERO
				notice(R.LORDS[i]+"离开，电脑接管",i)
		humans=mask

func fingerprint()->int:
	var values=[turn,boss,phase,winner,rng.state,monsters.size(),shots.size(),serial]
	for s in posts:values.append_array([s.team,int(s.progress*100),s.contender,s.guards_left,int(s.cleanup*10)])
	for t in teams:
		for u in t.people:
			if u.kind!="worker":values.append_array([u.id,u.cmd,u.hp,u.p.round()])
		values.append_array([t.score,t.race,t.hero_xp,t.hero_level,t.army,t.villagers,t.res,t.level,t.age,t.landmark_choice,t.landmark_snapshot(),t.items,t.buildings.size(),t.lord.p.round(),t.party,t.train_queue.size(),t.tree_queue.size(),t.underground_queue.size(),t.corpses.size(),t.mist_fields.size(),t.upkeep_remainder,t.worker_auto,t.labor_focus,t.research_snapshot(),t.queue_snapshot(),t.tech,t.cast.kind if t.cast!=null else ""])
	return hash(values)
