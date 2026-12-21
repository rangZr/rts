extends SceneTree
const Room=preload("res://game/infrastructure/net/lan_session.gd")
const Protocol=preload("res://game/infrastructure/net/protocol.gd")
const Game=preload("res://game/match.gd")
var host=Room.new()
var peer=Room.new()
var checks:=0
var failures:=0

func check(ok:bool,topic:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",topic)

func _initialize():
	run.call_deferred()

func sync_until(test:Callable):
	for i in 200:
		host.poll(0.001)
		peer.poll(0.001)
		if test.call():return true
		await process_frame
	return false

func run():
	check(Protocol.VERSION=="TIDE4" and Room.PORT==24931,"protocol version")
	check(Protocol.lobby(1,3,2,0,3)=="LOBBY 1 3 2 0 3","lobby fields")
	check(Protocol.start(2,8135,3,0,3)=="START 2 8135 3 0 3","start fields")
	check(Protocol.ask("party",-1,0)=="ASK party -1 0","ask fields")
	check(Protocol.step(4,3,-1,[[1,"party",-1,0]])=="STEP 4 3 -1 1 party -1 0","step fields")
	check(Protocol.parse("STEP 4 3 -1 1 party -1").is_empty(),"partial action")
	check(Protocol.parse("ASK party 0 a").is_empty(),"malformed ASK")
	check(host.create("127.0.0.1",25850),"open")
	for attempt in 2:
		check(peer.join("127.0.0.1",25850),"join "+str(attempt))
		check(await sync_until(func():return host.mask==3 and peer.mask==3),"lobby sync")
		check(peer.slot==1 and peer.tick==0 and peer.pending.is_empty(),"clean seat")
		if attempt==0:
			peer.close()
			check(await sync_until(func():return host.mask==1),"leave lobby")
	host.select_mode(2)
	host.race_select=3
	host.begin(2,8135)
	check(await sync_until(func():return peer.status=="starting"),"rejoin ready")
	check(peer.seed_value==8135 and peer.mode==2 and peer.race_select==3,"rejoin settings")
	var a=Game.new(host.mode,host.seed_value,0,host.race_select)
	var b=Game.new(peer.mode,peer.seed_value,0,peer.race_select)
	a.humans=host.mask
	b.humans=peer.mask
	b.viewer=peer.slot
	host.status="playing"
	peer.status="playing"
	peer.issue("party",-1)
	check(await sync_until(func():return host.queue.size()==1),"remote order")
	for i in 84:
		host.advance(a)
		if not await sync_until(func():return peer.pending.size()>0):
			check(false,"step delivery")
			break
		peer.advance(b)
	check(a.turn==84 and b.turn==84 and a.teams[1].party==4,"applied after reconnect")
	check(a.fingerprint()==b.fingerprint() and peer.problem=="","two checksum periods")
	host.close()
	peer.close()
	print("LAN reconnect ",checks," checks, ",failures," failures")
	quit(int(failures>0))
