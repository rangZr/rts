@tool
class_name SpawnSystem
extends "res://game/domain/systems/match_system.gd"

func unit(t:Model.Team,k:String,p:Vector2)->Model.Unit:
	var state=_owner.get_ref()
	var content_id="" if k in ["worker","lord"] else k
	var definition=Content.get_unit_def("worker" if k=="worker" else content_id)
	var runtime_key=definition.mechanic if definition!=null else k
	var hp=Content.hero_for(t.race).stats[0] if k=="lord" else definition.hp
	var attack_tags=definition.attack_tags.duplicate() if definition!=null else []
	var defense_tags=definition.defense_tags.duplicate() if definition!=null else []
	var u:=Model.Unit.new()
	u.kind=runtime_key
	u.content_id=content_id
	u.team=t.id
	u.id=state.new_id()
	u.p=p
	u.hp=hp
	u.max=hp
	u.path=PackedVector2Array()
	u.target=p
	u.dest=p
	u.walk=false
	u.face=1
	u.anim="idle"
	u.anim_time=state.rng.randf()
	u.task="idle"
	u.site=null
	u.labor=0
	u.work=0.0
	u.hold=0.0
	u.next=0.0
	u.personal=Vector2.ZERO
	u.dropoff=null
	u.riding=0
	u.moving=false
	u.ai=0.0
	u.away=false
	u.home=p
	u.cargo=-1
	u.locked=false
	u.safe=false
	u.cool=state.rng.randf_range(0.1,1.1)
	u.hurt=0.0
	u.stuck=0.0
	u.repath=false
	u.race=t.race
	u.damage_scale=1.0
	u.speed_scale=1.0
	u.range_scale=1.0
	u.attack_tags=attack_tags
	u.defense_tags=defense_tags
	u.signature=str(definition.signature) if definition!=null else ""
	u.supply=state.economy.unit_supply_for(t,content_id) if definition!=null else 1
	state.combat.init_unit(u)
	state.lookup[u.id]=u
	t.people.append(u)
	if k=="worker":t.villagers+=1
	elif k!="lord":t.army+=1
	return u

func mechanic_key(k:String)->String:
	var unit=Content.get_unit_def(k)
	return unit.mechanic if unit!=null else k

func unit_label(t:Model.Team,k:String)->String:
	if mechanic_key(k)=="worker":return R.race_unit_name(t.race,"worker")
	var definition=Content.get_unit_def(str(k))
	if definition!=null:return str(definition.name)
	return R.race_unit_name(t.race,mechanic_key(k))
