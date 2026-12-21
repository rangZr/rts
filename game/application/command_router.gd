@tool
class_name CommandRouter
extends RefCounted
const Catalog=preload("res://game/content/catalog.gd")
const Command=preload("battle_command.gd")
const Result=preload("command_result.gd")

func validate(state, command: Command) -> Result:
	if command.player_slot<0 or command.player_slot>=state.teams.size():
		return Result.new(&"invalid_slot","无效席位")
	if state.winner>=0: return Result.new(&"match_over","战斗已经结束")
	if Catalog.get_unit_def(command.command_id)==null:
		return Result.new(&"unknown_content","无效指令")
	return Result.new()
