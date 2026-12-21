extends "res://tests/golden/replay.gd"
## Run from verify_golden_history.py --compare-live using a private archived simulator.
var ticks:=0
var comparisons:=0

func compare(archive,mode:int,seed_int:int,race:int,limit:int)->bool:
	var old=archive.Game.new(mode,seed_int,0,race)
	var live=Game.new(mode,seed_int,0,race)
	var commands=[]
	var prefix="mode=%d seed=%d race=%d "%[mode,seed_int,race]
	var orders={1:"sword",36:"bow",158:"spear"}
	for n in range(limit+1):
		var mismatch=old.turn!=live.turn or old.rng.state!=live.rng.state or old.fingerprint()!=live.fingerprint()
		if mismatch or n%25==0 or old.winner>=0 or n==limit:
			var expected=archive.snapshot(old,commands)
			var actual=snapshot(live,commands)
			comparisons+=1
			if mismatch or expected!=actual:
				var diff=[]
				for key in expected:
					if expected[key]!=actual.get(key):diff.append(key)
				printerr("FAIL ",prefix,"tick=",n," mismatch ",diff," old=",old.fingerprint()," new=",live.fingerprint())
				return false
		if old.winner>=0 or n==limit:break
		if orders.has(n):
			var key=orders[n]
			var old_result=old.apply_order(0,key)
			var result=live.session.order(0,key)
			if (old_result=="")!=result.ok:
				printerr("FAIL order ",prefix,n," ",key," ",old_result," ",result.text)
				return false
			commands.append([n,key,result.ok])
		old.step()
		live.step()
		ticks+=1
	print("PARITY ",prefix,"ticks=",old.turn," winner=",old.winner," checksum=",old.fingerprint())
	return true

func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("res://artifacts/history-"):
		printerr("Run python tools/verify_golden_history.py --compare-live")
		quit(1)
		return
	var archive=load(args[0]).new()
	for mode in [2,0,1]:
		for race in 4:
			if not compare(archive,mode,60717+race*123+mode*11,race,[3200,6500,2000][mode]):
				quit(1)
				return
	print("COMPARISON ",ticks," paired ticks, ",comparisons," snapshots, 0 failures")
	quit(0)
