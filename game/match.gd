@tool
extends "res://game/domain/model/match_state.gd"
## Composition and temporary forwarding methods for pre-session callers.
const Session=preload("res://game/application/battle_session.gd")
const Visuals=preload("res://game/content/visuals.gd")
var session=Session.new(self)
var troops=preload("res://game/tactics.gd").new(self)

func initialize(variant:=0, fixed_seed:=0,map_no:=0,race_no:=0):
	return setup.initialize(variant,fixed_seed,map_no,race_no)

func content_id_for(t:Model.Team,k:String)->String:
	return spawn.content_id_for(t,k)

func roster_for_building(t:Model.Team,building_kind:String)->Array:
	return production.roster_for_building(t,building_kind)

func unit_art_key(k:String)->String:
	return Visuals.unit_sheet(k)

func runtime_mechanic_key(content_id:String, fallback:String="")->String:
	return spawn.runtime_mechanic_key(content_id,fallback)

func guardian_struck(m:Model.Monster,dmg:int,team:int):
	return objective.guardian_struck(m,dmg,team)

func _make(t:Model.Team,k:String,c:Vector2i,ready:=false)->Model.Building:
	return construction.make(t,k,c,ready)

func unit(t:Model.Team,k:String,p:Vector2)->Model.Unit:
	return spawn.unit(t,k,p)

func make_corpse(v:Model.Vital,owner_team:int=-1):
	return combat.make_corpse(v,owner_team)

func hero_xp(t:Model.Team,amount:int):
	return ability.hero_xp(t,amount)

func hero_cast(t:Model.Team,slot:int)->String:
	return ability.hero_cast(t,slot)

func civilian_cap(t:Model.Team)->int:
	return economy.civilian_cap(t)

func military_cap(t:Model.Team)->int:
	return economy.military_cap(t)

func count(t:Model.Team,k:String)->int:
	return economy.count(t,k)

func first(t:Model.Team,k:String):
	return economy.first(t,k)

func has_room(t:Model.Team)->bool:
	return economy.has_room(t)

func rebuild_paths(t:Model.Team):
	return movement.rebuild_paths(t)

func walkable(t:Model.Team,c:Vector2i)->bool:
	return movement.walkable(t,c)

func _wall_tiles(a:Vector2i,b:Vector2i)->Array:
	return construction.wall_tiles(a,b)

func check_wall(t:Model.Team,tiles:Array)->String:
	return construction.check_wall(t,tiles)

func near_tile(t:Model.Team,c:Vector2i,origin:=Vector2.INF)->Vector2i:
	return movement.near_tile(t,c,origin)

func check_site(t:Model.Team,k:String,c:Vector2i,paths:=true)->String:
	return construction.check_site(t,k,c,paths)

func _resource_nodes(t:Model.Team,k:String)->Array:
	return economy.resource_nodes(t,k)

func _nearest_dropoff(t:Model.Team,k:String,p:Vector2):
	return economy.nearest_dropoff(t,k,p)

func farm_food_per_minute(t:Model.Team,farm:Model.Building)->int:
	return economy.farm_food_per_minute(t,farm)

func go(t:Model.Team,u:Model.Unit,dest:Vector2):
	return movement.go(t,u,dest)

func price(t:Model.Team,k:String)->Array:
	return economy.price(t,k)

func landmark_price(id:String)->Array:
	return economy.landmark_price(id)

func army_supply(t:Model.Team)->int:
	return economy.army_supply(t)

func unit_supply_for(t:Model.Team,k:String)->int:
	return economy.unit_supply_for(t,k)

func has_room_for(t:Model.Team,k:String)->bool:
	return economy.has_room_for(t,k)

func credit_taxed_gold(t:Model.Team,amount:int)->int:
	return economy.credit_taxed_gold(t,amount)

func can(t:Model.Team,k:String)->String:
	return economy.can(t,k)

func spend(t:Model.Team,k:String):
	return economy.spend(t,k)

func build(t:Model.Team,k:String,c:Vector2i)->String:
	return construction.build(t,k,c)

func build_wall(t:Model.Team,tiles:Array)->String:
	return construction.build_wall(t,tiles)

func make_gate(t:Model.Team,b:Model.Building)->String:
	return construction.make_gate(t,b)

func toggle_gate(t:Model.Team,b:Model.Building):
	return construction.toggle_gate(t,b)

func toggle_gate_auto(t:Model.Team,b:Model.Building):
	return construction.toggle_gate_auto(t,b)

func command(t:Model.Team,k:String,target=null)->String:
	return session.order(t.id,k,int(target.x) if target!=null else 0,int(target.y) if target!=null else 0,target==null).text

func mechanic_key(k:String)->String:
	return spawn.mechanic_key(k)

func unit_label(t:Model.Team,k:String)->String:
	return spawn.unit_label(t,k)

func unit_stats(u:Model.Unit)->Array:
	return combat.unit_stats(u)

func enqueue_research(t:Model.Team,k:String)->String:
	return production.enqueue_research(t,k)

func start_landmark(t:Model.Team,id:String,target=null)->String:
	return construction.start_landmark(t,id,target)

func _worker(t:Model.Team,u:Model.Unit,dt:float):
	return economy.worker(t,u,dt)

func cancel_training(t:Model.Team,index:int)->String:
	return production.cancel_training(t,index)

func direct(t:Model.Team,p:Vector2)->bool:
	return movement.direct(t,p)

func _flight(p:Vector2)->float:
	return ability.flight_time(p)

func power(t:Model.Team,k:String)->int:
	return ability.power(t,k)

func travel(t:Model.Team,k:String)->float:
	return ability.travel(t,k)

func _interrupt(t:Model.Team):
	return ability.interrupt(t)

func missile(i:int,k:String,origin:Vector2,hit:Vector2,dmg:int,duration:float,enemy=null):
	return combat.missile(i,k,origin,hit,dmg,duration,enemy)

func _hurt_boss(s:Model.Projectile):
	return combat.hurt_boss(s)

func night()->bool:
	return wave.night()

func boss_shore(p:Vector2)->bool:
	return combat.boss_shore(p)

func apply_order(slot:int,k:String,x:int=0,y:int=0)->String:
	return session.order(slot,k,x,y).text

func execute(order):
	return orders.execute(order)

func network_step(mask:int,orders:Array):
	var protocol=preload("res://game/infrastructure/net/protocol.gd")
	return session.network_step(mask,protocol.decode(orders,session))
