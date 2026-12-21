extends SceneTree
const Protocol=preload("res://game/infrastructure/net/protocol.gd")
const Game=preload("res://game/match.gd")
const Catalog=preload("res://game/content/catalog.gd")
const ID="human_spearman"
var failures=0

func check(value: bool, label: String):
	if not value:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	var local=Game.new(0,6351)
	var peer=Game.new(0,6351)
	var unit=Catalog.get_unit_def(ID)
	var card=local.session.view.production_card(0,ID)
	check(card.name=="长枪兵" and card.description!="" and card.cost==[5,0,0,4] and card.time==4,"card values")
	check(card.visual_id=="0/lancer_run" and card.is_read_only(),"art and ownership")
	var team=local.teams[0]
	var n=team.people.size()
	check(local.session.order(0,ID).text=="","click")
	check(team.res==[43,55,25,36] and team.trains[0].remain==4.0,"paid training time")
	local.step()
	peer.session.network_step(1,Protocol.decode([[0,ID,0,0]],peer.session))
	for i in 85:
		local.step()
		peer.session.network_step(1,Protocol.decode([],peer.session))
	check(peer.fingerprint()==local.fingerprint(),"LAN production matches local")
	var recruit=team.people.back()
	check(team.people.size()>n and recruit.content_id==ID and recruit.max==unit.hp,"completion")
	check(local.combat.unit_stats(recruit)==unit.combat_stats() and local.combat.unit_stats(recruit).is_read_only(),"AI and simulation use same stats")
	var target=local.teams[1].lord
	var hp=target.hp
	local.combat.hit(target,unit.attack,0)
	check(target.hp<hp,"combat damage")
	team.res=[0,0,0,0]
	check(local.session.order(0,ID).code==&"insufficient_resources","stable cost failure")
	print("SPEARMAN ",failures," failures")
	quit(int(failures>0))
