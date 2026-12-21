extends SceneTree
const State=preload("res://game/domain/model/match_state.gd")
const Model=preload("res://game/domain/model/types.gd")
var failures=0

func check(value: bool, label: String):
	if not value:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	var state=State.new(0,7719)
	state.humans=15
	var team=state.teams[0]
	var unit=team.lord
	var hall=team.buildings[0]
	var objective=state.posts[0]
	state.emit("ring",unit.p)
	state.combat.missile(0,"arrow",team.base,state.CENTER,5,0.8)
	check(team is Model.Team and unit is Model.Unit and hall is Model.Building,"typed settlement")
	check(state.shots[0] is Model.Projectile and objective is Model.Objective,"projectile and objective")
	check(state.effects[0] is Model.Event,"match event")
	for pair in [[team,"worker_timer"],[unit,"content_id"],[hall,"builder"],[objective,"guards_left"],[state.shots[0],"due"],[state.effects[0],"age"]]:
		var fields=pair[0].get_property_list().map(func(info):return String(info.name))
		check(pair[1] in fields and pair[1]+"_typo" not in fields and not (pair[0] is Dictionary),"declared field "+pair[1])
	for i in 60:state.step()
	check(state.turn==60 and state.boss==state.full-5,"domain-only step without scene input")
	print("STATE TYPES ",failures," failures")
	quit(int(failures>0))
