extends SceneTree
const Model=preload("res://game/domain/model/types.gd")
const Game=preload("res://game/match.gd")
const R=preload("res://game/rules.gd")
var failures:=0
func check(ok:bool,msg:String):
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
func _initialize():
	var g=Game.new(0,7711,0,0)
	var t=g.teams[0]
	check(g.economy.can(t,"verdict")!="","verdict locked before research")
	t.level=3
	t.age=3
	# Human V2 unlocks the public verdict after its dedicated research.
	t.tech.final_verdict=1
	t.mana=100.0
	g.construction.make(t,"school",R.adapt(0,Vector2i(4,1)),true)
	check(g.economy.can(t,"verdict")=="","verdict unlocks at age III")
	check(g.session.order(t.id,"verdict",0,0,true).text=="","verdict starts")
	check(t.mana==20.0 and t.cool.verdict==120.0,"verdict cost and cooldown")
	g.ability.interrupt(t)
	check(t.mana==60.0 and t.cool.verdict==30.0,"verdict interrupt refund")
	var lethal=Game.new(0,7712,0,0)
	lethal.full=1000
	lethal.boss=100
	lethal.combat.hurt_boss(verdict(80))
	check(lethal.boss==0 and lethal.winner==0,"execution threshold")
	var hit=Game.new(0,7713,0,0)
	hit.full=1000
	hit.boss=500
	hit.combat.hurt_boss(verdict(800))
	check(hit.boss==420 and hit.winner<0,"fixed eight percent hit")
	print("V2 VERDICT ",4-failures," checks, ",failures," failures")
	quit(0 if failures==0 else 1)

func verdict(power:int):
	var shot=Model.Projectile.new()
	shot.kind="verdict"
	shot.pow=power
	return shot
