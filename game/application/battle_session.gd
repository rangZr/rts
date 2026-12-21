@tool
class_name BattleSession
extends RefCounted

const Router=preload("command_router.gd")
const Command=preload("battle_command.gd")
const Result=preload("command_result.gd")
const ReadModel=preload("battle_read_model.gd")
const R=preload("res://game/rules.gd")
signal resolved(command, result, ai)
var _source: WeakRef
var view: ReadModel:
	get:return read_view()
var router=Router.new()
var _sequences=[0,0,0,0]
var _accumulator=0.0

func _init(state):
	_source=weakref(state)
	state.ai.order=ai_order
	state.ai.squad=ai_squad

func read_view(ui: Dictionary={}) -> ReadModel:
	return ReadModel.new(_source.get_ref(),ui)

func tick() -> int:
	return _source.get_ref().turn

func next_sequence(slot: int) -> int:
	return _sequences[slot] if slot>=0 and slot<4 else -1

func order(slot: int, id: String, x:=0, y:=0, auto_site:=false) -> Result:
	return submit(Command.new(id,slot,tick(),next_sequence(slot),{"x":x,"y":y,"auto_site":auto_site}))

func ai_order(slot: int, id: String, x:=0, y:=0) -> Result:
	return submit(Command.new(id,slot,tick(),next_sequence(slot),{"x":x,"y":y,"auto_site":true}),true)

func ai_squad(slot: int, action: String, group: Array, target_id:=0) -> Result:
	var parts=PackedStringArray([action])
	for unit in group:parts.append(str(unit.id))
	return ai_order(slot,"~".join(parts),target_id)

func submit(command: Command, ai:=false) -> Result:
	var game=_source.get_ref()
	var slot=command.player_slot
	var expected=next_sequence(slot)
	var result=router.validate(game,command,expected,ai)
	if result.ok:
		_sequences[slot]+=1
		result=game.apply_command(command)
	elif result.code in [&"invalid_payload",&"invalid_group",&"unknown_content"]:
		# Invalid actions still occupy their position in a lockstep frame.
		_sequences[slot]+=1
	resolved.emit(command,result,ai)
	return result

func advance_time(dt: float, advance_network: Callable=Callable()):
	var game=_source.get_ref()
	_accumulator+=dt
	while _accumulator>=R.STEP and game.winner<0:
		if advance_network.is_valid():advance_network.call(game)
		else:game.step()
		_accumulator-=R.STEP

func network_step(mask: int, commands: Array) -> Array:
	var game=_source.get_ref()
	game.update_humans(mask)
	var results=[]
	for command in commands:
		var result=submit(command)
		results.append(result)
		if not result.ok and command.player_slot==game.viewer:game.complaints.append(result.text)
	game.step()
	return results
