extends SceneTree
const Sim=preload("res://game/match.gd")
const R=preload("res://game/rules.gd")
var failures:=0
var checks:=0

func verify(ok:bool,what:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _initialize():
	verify(R.MAPS.size()==1 and R.MAPS[0]=="翠绿王境","single land map")
	var g=Sim.new(2,81,1)
	verify(g.map_index==0 and g.meadow,"map parameter is forced to land")
	var t=g.teams[0]
	t.worker_auto=false
	verify(not ("wanderers" in t) and not ("recruit" in t) and not ("minion_time" in t),"no opening wanderers")
	var start_food=t.res[3]
	for i in 240:g.step()
	verify(t.res[3]>=start_food,"food is not periodically consumed")
	verify(not g.setup.has_method("add_wanderer") and not (t.people+t.objects+g.lookup.values()).any(func(obj):return obj.kind=="wanderer"),"no delayed wanderer spawn")
	verify(not g.shots.any(func(s):return s.kind=="arrow"),"town hall does not fire boss arrows")
	verify(g.winner>=0 or g.boss>0,"simulation remains valid")
	var before=g.fingerprint()
	g.step()
	verify(g.fingerprint()!=before or g.winner>=0,"deterministic state advances")
	print("SIMULATION ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
