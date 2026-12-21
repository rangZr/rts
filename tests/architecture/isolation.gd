extends SceneTree
## Prove that the core can tick without a scene, window, renderer, audio or LAN.
const State=preload("res://game/domain/model/match_state.gd")
const Session=preload("res://game/application/battle_session.gd")
var checks:=0
var failures:=0

func check(ok:bool,name:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",name)

func _initialize():
	var state=State.new(0,729)
	var other=State.new(0,729)
	for i in 250:
		state.step()
		other.step()
	check(state.turn==250 and state.fingerprint()==other.fingerprint(),"standalone repeatability")
	check(not state.ai.order.is_valid() and not state.ai.squad.is_valid(),"no upstream dependencies")
	var session=Session.new(state)
	var t=state.teams[0]
	var selected=t.people[0]
	var inputs={"selection":[selected.id],"selected_id":selected.id,"groups":{1:[selected.id]}}
	var frame=session.read_view(inputs)
	check(frame.ui.selected.id==selected.id,"selected copy")
	check(frame.ui.is_read_only() and frame.ui.groups[1].is_read_only(),"nested selection frozen")
	check(frame.teams[0].people.is_read_only() and frame.teams[0].people[0].is_read_only(),"people frozen")
	check(frame.teams[0].res.is_read_only() and frame.teams[0].tech.is_read_only(),"resources frozen")
	check(frame.teams[0].buildings[0].is_read_only() and frame.posts[0].is_read_only(),"map frozen")
	var gold=frame.teams[0].res[0]
	var hp=frame.ui.selected.hp
	inputs.groups[1].clear()
	t.res[0]+=77
	selected.hp-=1
	check(frame.teams[0].res[0]==gold and frame.ui.selected.hp==hp,"frame detached from simulation")
	check(frame.ui.groups[1].size()==1,"frame detached from window")
	var next=session.read_view()
	check(next.teams[0].res[0]==gold+77 and next.teams[0].people[0].hp==hp-1,"fresh view")
	check(frame.unit_info("human_spearman").is_read_only() and frame.equipment("iron_seal").is_read_only(),"immutable content view")
	check(frame.hero_skill_names(0).is_read_only() and frame.roster_names(0).is_read_only(),"immutable labels")
	check(session.order(0,"worker").code==&"unknown_content","hidden units cannot train")
	print("ISOLATION ",checks," checks, ",failures," failures")
	quit(int(failures>0))
