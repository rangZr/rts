@tool
extends "res://game/domain/model/match_state.gd"
## Bind a simulation aggregate to its only command session.
const Session=preload("res://game/application/battle_session.gd")
var session=Session.new(self)
