@tool
class_name CommandRouter
extends RefCounted
const Catalog=preload("res://game/content/catalog.gd")
const Alias=preload("res://game/content/legacy_aliases.gd")
const Command=preload("battle_command.gd")
const Result=preload("command_result.gd")
const SQUAD=["march","attack","follow","capture","boss","stance","hold","rallycamp"]
const ACTIONS=["move","go","party","rally","cancel_train","crown","trade","repair",
	"gate","gate_auto","gate_toggle","worker_auto_toggle","focus_next","recruit",
	"hero1","hero2","hero3","meteor","thunder","verdict","soulmist"]

func validate(state, command: Command, expected: int, ai: bool) -> Result:
	var slot=command.player_slot
	if slot<0 or slot>=state.teams.size():return Result.new(&"invalid_slot","无效席位")
	if command.tick<state.turn:return Result.new(&"expired_tick","指令已过期")
	if command.tick>state.turn:return Result.new(&"future_tick","指令尚未到达执行时间")
	if command.sequence!=expected:return Result.new(&"invalid_sequence","指令序号无效")
	if state.is_player(slot)==ai:return Result.new(&"wrong_controller","无法控制该席位")
	if state.winner>=0:return Result.new(&"match_over","战斗已经结束")
	for key in command.payload:
		if key not in ["x","y","auto_site"]:return Result.new(&"invalid_payload","无效指令")
		var value=command.payload[key]
		if key=="auto_site":
			if value is not bool:return Result.new(&"invalid_payload","无效指令")
		elif value is not int or value< -1000000 or value>1000000:
			return Result.new(&"invalid_payload","无效坐标")
	var race=state.teams[slot].race
	var id=String(command.command_id)
	var p=command.payload
	if id.contains("~"):
		var bits=id.split("~")
		id=bits[0]
		if (id=="wall" and bits.size()!=5) or (id!="wall" and (id not in SQUAD or bits.size()>65)):
			return Result.new(&"invalid_group","无效指令")
		var ids=[]
		for i in range(1,bits.size()):
			if not bits[i].is_valid_int() or bits[i].length()>8:
				return Result.new(&"invalid_group","无效指令")
			ids.append(int(bits[i]))
		if id=="wall" and (absi(ids[0]-ids[2])>=128 or absi(ids[1]-ids[3])>=128):
			return Result.new(&"invalid_group","无效城墙指令")
		p.ids=ids
		p.category="wall" if id=="wall" else "squad"
	elif id in ACTIONS:
		p.category="action"
	else:
		if not id.is_valid_ascii_identifier(): id=Alias.display_id(race,id)
		var unit=Catalog.get_unit_def(id)
		if unit!=null and unit.playable:
			p.category="training"
		elif Catalog.get_building_def(id)!=null and id not in ["hall","wall"]:
			p.category="building"
		elif Catalog.get_landmark_def(id)!=null:
			p.category="landmark"
		elif Catalog.get_tech_def(id)!=null:
			p.category="technology"
		else:
			var canonical=Alias.resolve(race,id)
			if canonical.is_empty():return Result.new(&"unknown_content","无效指令")
			p.quote_key=id
			id=canonical
			p.category="training"
	command.command_id=StringName(id)
	return Result.new()
