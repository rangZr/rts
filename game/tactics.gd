@tool
extends RefCounted
const Model=preload("res://game/domain/model/types.gd")
## Selection orders, formations and map objectives shared by all human slots.
var _owner: WeakRef

func _init(state):
	_owner=weakref(state)


func unit_stats(u:Model.Unit)->Array:
	return _owner.get_ref().combat.unit_stats(u)

func init_unit(u:Model.Unit):
	return _owner.get_ref().combat.init_unit(u)

func troops_of(t:Model.Team,with_lord:=false)->Array:
	return _owner.get_ref().combat.troops_of(t,with_lord)

func can_select(u:Model.Unit)->bool:
	return _owner.get_ref().combat.can_select(u)

func site(g,t:Model.Team,k:String,c:Vector2i,paths:bool)->String:
	return _owner.get_ref().construction.site(t,k,c,paths)

func receive(g,t:Model.Team,order:String,ids:Array,x:int,y:int)->String:
	return _owner.get_ref().movement.receive(t,order,ids,x,y)

func send(g,t:Model.Team,list:Array,order:String,pos:Vector2,target=null):
	return _owner.get_ref().movement.send(t,list,order,pos,target)

func refresh_buckets(g):
	return _owner.get_ref().combat.refresh_buckets()

func _register(obj:Model.Vital):
	return _owner.get_ref().combat._register(obj)

func enemy(t:Model.Team,p:Vector2,r:float,other:bool,buildings:=true):
	return _owner.get_ref().combat.enemy(t,p,r,other,buildings)

func hit(g,v:Model.Vital,amount:int,source:int):
	return _owner.get_ref().combat.hit(v,amount,source)

func _walk_to(g,u,dt,speed):
	return _owner.get_ref().movement._walk_to(u,dt,speed)

func _strike(g,t,u,v,stats):
	return _owner.get_ref().combat.strike(t,u,v,stats)

func _tag_multiplier(u:Model.Unit,v):
	return _owner.get_ref().combat._tag_multiplier(u,v)

func move(g,t:Model.Team,u:Model.Unit,dt:float):
	return _owner.get_ref().movement.move(t,u,dt)

func maintain(g,t:Model.Team,dt:float):
	return _owner.get_ref().combat.maintain(t,dt)


func guardian_step(g,dt:float):
	return _owner.get_ref().objective.guardian_step(dt)

func objectives(g,dt:float):
	return _owner.get_ref().objective.objectives(dt)

func plan(g,t:Model.Team,dt:float):
	return _owner.get_ref().ai.plan(t,dt)

# Local collision steering. Small corrections leave A* in charge of the route.
func space_out(g):
	return _owner.get_ref().movement.space_out()

func reroute(g,t:Model.Team,b:Model.Building):
	return _owner.get_ref().movement.reroute(t,b)

func riptide(g):
	return _owner.get_ref().wave.riptide()

func finale(g):
	return _owner.get_ref().wave.finale()
