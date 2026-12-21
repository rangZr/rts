extends SceneTree
## Timed interval excludes world generation, warmup and serialization.
const Game = preload("res://game/match.gd")
func _initialize():
	var samples=[]
	var last=0
	for run in 8:
		var g=Game.new(0,9911,0,0)
		var start=Time.get_ticks_usec()
		for i in 1000:g.step()
		var elapsed=Time.get_ticks_usec()-start
		if g.turn!=1000 or g.teams.size()!=4 or (run>0 and g.fingerprint()!=last):
			printerr("FAIL incomplete or nondeterministic benchmark")
			quit(1)
			return
		last=g.fingerprint()
		if run>0:samples.append(elapsed)
	var ordered=samples.duplicate()
	ordered.sort()
	var result={"teams":4,"ticks":1000,"seed":9911,"median_us":ordered[3],"samples_us":samples,"fingerprint":str(last)}
	var file=FileAccess.open("res://artifacts/performance.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(result,"\t")+"\n")
	file.close()
	print("BENCH ",JSON.stringify(result))
	quit(0)
