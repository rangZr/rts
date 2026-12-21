@tool
class_name SpawnSystem
extends "res://game/domain/systems/match_system.gd"

func content_id_for(t:Model.Team,k:String)->String:
	var requested:=str(k)
	if Content.get_unit_def(requested)!=null:return requested
	if requested in ["worker","lord"]:return ""
	var mechanic:String=mechanic_key(requested)
	if t.race==0:
		var human_id={"spear":"human_spearman","sword":"human_shieldguard","bow":"human_gunner","raider":"human_knight","mage":"human_witch","monk":"human_priest"}.get(mechanic,"")
		if human_id!="":return human_id
	var race_name=["","elf","orc","undead"][clampi(int(t.race),1,3)]
	var legacy_id="legacy_"+race_name+"_"+mechanic
	return legacy_id if Content.get_unit_def(legacy_id)!=null else ""

func runtime_mechanic_key(content_id:String, fallback:String="")->String:
	if content_id.is_empty():return mechanic_key(fallback)
	var extended_runtime={
		"legacy_elf_tree":"spear","legacy_elf_deer":"monk",
		"legacy_orc_shaman":"monk","legacy_orc_rhino":"spear",
		"legacy_undead_necromancer":"mage","legacy_undead_dragon":"raider"}
	if extended_runtime.has(content_id):return str(extended_runtime[content_id])
	var parts=content_id.split("_")
	if content_id.begins_with("legacy_") and parts.size()>=3:return parts[2]
	return mechanic_key(content_id)

func unit(t:Model.Team,k:String,p:Vector2)->Model.Unit:
	var state=_owner.get_ref()
	var content_id:=content_id_for(t,str(k))
	var definition=Content.get_unit_def(content_id)
	var runtime_key:=runtime_mechanic_key(content_id,str(k))
	var base_stats:Array=R.SOLDIER.get(runtime_key,R.SOLDIER["sword"])
	var hp=100 if runtime_key in ["worker","lord"] else base_stats[0]
	var attack_tags=R.UNIT_ATTACK_TAGS.get(runtime_key,[]).duplicate()
	var defense_tags=R.UNIT_DEFENSE_TAGS.get(runtime_key,[]).duplicate()
	var damage_scale:=1.0
	var speed_scale:=1.0
	var range_value:=1.0
	if definition!=null:
		hp=int(definition.hp)
		attack_tags=definition.attack_tags.duplicate()
		defense_tags=definition.defense_tags.duplicate()
		# UnitDef values are already final values. Keep the legacy runtime
		# multipliers at one so the combat and HUD paths cannot apply them twice.
		damage_scale=1.0
		speed_scale=1.0
	var class_index=R.TROOPS.find(runtime_key)
	if definition==null and class_index>=0:
		# Unknown compatibility keys retain the old base values. All playable
		# combat units resolve through ContentCatalog before reaching here.
		hp=R.SOLDIER.get(runtime_key,R.SOLDIER["sword"])[0]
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
	u.damage_scale=damage_scale
	u.speed_scale=speed_scale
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
	return str(R.HUMAN_V2_ALIAS.get(k,k))

func unit_label(t:Model.Team,k:String)->String:
	var definition=Content.get_unit_def(str(k))
	if definition!=null:return str(definition.name)
	return R.race_unit_name(t.race,mechanic_key(k))
