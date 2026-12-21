@tool
class_name BattleSession
extends RefCounted

const Router=preload("command_router.gd")
const Command=preload("battle_command.gd")
const ReadModel=preload("battle_read_model.gd")
var _source: WeakRef
var view: ReadModel
var router=Router.new()

func _init(state):
	_source=weakref(state)
	view=ReadModel.new(state)

func order(slot: int, id: String, x:=0, y:=0):
	var game=_source.get_ref()
	return submit(Command.new(id,slot,game.turn,0,{"x":x,"y":y}))

func submit(command: Command):
	var game=_source.get_ref()
	var result=router.validate(game,command)
	if not result.ok: return result
	return game.apply_command(command)
