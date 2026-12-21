extends SceneTree
const Room=preload("res://game/infrastructure/net/lan_session.gd")
const Match=preload("res://game/match.gd")
const R=preload("res://game/rules.gd")
var peers=[]
var games=[]
var failures=0
var rejected=[{}, {}, {}, {}]

func _initialize():
	run.call_deferred()

func check(ok:bool,txt:String):
	if not ok:
		printerr("FAIL ",txt)
		failures+=1
	else:print("PASS ",txt)

func pump():
	for a in peers:
		a.poll(0.001)
		if a.problem!="":
			printerr("FAIL ",a.problem)
			quit(1)
			return false
	return true

func record(command,result,ai,seat):
	if ai:return
	var key=String(command.command_id)
	if key in ["wall~-2~-1~1~-1","gate_toggle","recruit"]:
		var expected=&"invalid_group" if key.contains("~") else &"unknown_content"
		if result.code==expected:rejected[seat][[command.player_slot,key]]=true

func run():
	var host=Room.new()
	var map_id=0
	host.map_id=map_id
	peers.append(host)
	check(host.create("127.0.0.1",25849),"localhost lobby")
	if not host.host:
		quit(1)
		return
	for i in 3:
		var a=Room.new()
		peers.append(a)
		check(a.join("127.0.0.1",25849),"join")
	for t in 150:
		if not pump():return
		if peers.all(func(p):return p.mask==15):break
		await process_frame
	check(peers.all(func(p):return p.mask==15),"all four seats")
	host.begin(2,81523)
	for t in 100:
		if not pump():return
		if peers.all(func(p):return p.status=="starting"):break
		await process_frame
	check(peers.all(func(p):return p.status=="starting" and p.seed_value==81523),"host seed")
	for a in peers:
		var g=Match.new(a.mode,a.seed_value,a.map_id,a.race_select)
		g.viewer=a.slot
		g.humans=a.mask
		games.append(g)
		a.status="playing"
		# Send obsolete tokens over TCP, followed in the same batch by a valid command.
		g.session.resolved.connect(record.bind(a.slot))
		a.issue("wall~-2~-1~1~-1")
		a.issue("gate_toggle",g.teams[a.slot].buildings[0].id)
		a.issue("recruit")
		a.issue("party",-1)
		var team=g.teams[a.slot]
		if g.meadow:
			var squad=PackedStringArray(["capture"])
			for u in g.combat.troops_of(team):squad.append(str(u.id))
			a.issue("~".join(squad),g.posts[a.slot].id,0)
		var c=R.adapt(a.slot,Vector2i(6,-2))
		a.issue("bolt",c.x,c.y)
	# Exercise different player actions, one client dropping and an AI takeover.
	for n in 5800:
		if n==100:
			var team=games[2].teams[2]
			var dest=team.base+Vector2(-115,88)
			peers[2].issue("march~"+str(team.lord.id),int(dest.x),int(dest.y))
		if n==111:peers[2].issue("hold~"+str(games[2].teams[2].lord.id))
		if n==145:peers[3].close()
		if n%30==10:
			peers[n%3].issue("thunder")
			peers[(n+1)%3].issue("meteor")
		if not pump():return
		for i in peers.size():peers[i].advance(games[i])
		if games[0].winner>=0 and games[1].winner>=0 and games[2].winner>=0:break
		if n%14==0:await process_frame
	for seat in peers.size():
		check(rejected[seat].size()==12,"all 12 removed commands rejected on peer "+str(seat))
	check(host.mask==7,"disconnected seat taken over")
	check(games.all(func(g):return g.map_index==0),"all peers use the only land map")
	check(games.all(func(g):return g.meadow),"all peers use land simulation")
	check(games[0].winner>=0,"complete game")
	check(games[0].teams.all(func(t):return t.party==4),"all peers issue orders")
	for g in games.slice(0,3):
		check(g.fingerprint()==games[0].fingerprint(),"same simulation state")
		print("seat=",g.viewer," tick=",g.turn," winner=",g.winner," blow=",g.lethal)
	for a in peers:a.close()
	print("LAN failures ",failures)
	quit(0 if failures==0 else 1)
