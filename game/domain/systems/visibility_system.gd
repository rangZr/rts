@tool
class_name VisibilitySystem
extends "res://game/domain/systems/match_system.gd"

func refresh():
	var state=_owner.get_ref()
	if state.turn%6==1:
		state.field.fog.reveal(state.teams[state.viewer],state.wave.night(),state.turn)

func reset_viewer():
	var state=_owner.get_ref()
	state.field.fog.seen.fill(0)
	state.field.fog.reveal(state.teams[state.viewer],false,-2)
