extends SceneTree
const Game=preload("res://game/match.gd")
func _initialize():
	var game=Game.new(0,7331,0,3)
	var team=game.teams[0]
	var cost=game.economy.price(team,"sword")
	if cost[3]!=0 or cost[0]<9:
		printerr("undead food conversion failed")
		quit(1)
	else:
		print("V2 ECONOMY OK")
		quit(0)
