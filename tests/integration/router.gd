extends SceneTree
const Game=preload("res://game/match.gd")
const Command=preload("res://game/application/battle_command.gd")
const Protocol=preload("res://game/infrastructure/net/protocol.gd")
var failures=0
var seen=[]

func check(ok: bool, label: String):
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func retired_orders():
	var local=Game.new(0,7117)
	var peer=Game.new(0,7117)
	var control=Game.new(0,7117)
	var rows=[]
	var expected=[]
	var keys=["wall","wall~-2~-1~1~-1","gate","gate_auto","gate_toggle","wanderer","recruit"]
	for key in keys:
		var id=local.teams[0].buildings[0].id
		var ask=Protocol.parse(Protocol.ask(key,id,0))
		rows.append([0,ask.key,ask.x,ask.y])
		var code=&"invalid_group" if key.contains("~") else &"unknown_content"
		expected.append(code)
		check(local.session.order(0,key,id,0).code==code,"local rejection "+key)
		check(local.session.ai_order(1,key,id,0).code==code,"AI rejection "+key)
	check(local.session.next_sequence(0)==keys.size() and local.session.next_sequence(1)==keys.size(),"rejected sequences consumed")
	rows.append([0,"party",-1,0])
	expected.append(&"ok")
	check(local.session.order(0,"party",-1,0).ok and control.session.order(0,"party",-1,0).ok,"valid order after removal")
	var frame=Protocol.parse(Protocol.step(1,1,-1,rows))
	check(frame.batch==rows,"TIDE4 retains every position in the batch")
	var results=peer.session.network_step(frame.mask,Protocol.decode(frame.batch,peer.session))
	check(results.map(func(r):return r.code)==expected,"LAN rejects retired actions then accepts valid action")
	check(peer.session.next_sequence(0)==rows.size() and peer.session.next_sequence(0)==local.session.next_sequence(0),"same sequence after frame")
	local.step()
	control.step()
	for step in 200:
		local.step()
		control.step()
		peer.session.network_step(1,[])
		if step%20==19:
			check(local.fingerprint()==peer.fingerprint() and local.fingerprint()==control.fingerprint(),"no gameplay effect after "+str(step+1))
			check(local.rng.state==peer.rng.state and local.rng.state==control.rng.state,"unchanged RNG")

func _initialize():
	retired_orders()
	var local=Game.new(0,9012)
	var peer=Game.new(0,9012)
	var session=local.session
	session.resolved.connect(func(command,result,ai):seen.append([command.command_id,command.sequence,result.code,ai]))
	var before=local.fingerprint()
	for invalid in [[-1,0,"expired_tick"],[1,0,"future_tick"],[0,7,"invalid_sequence"]]:
		check(session.submit(Command.new("party",0,invalid[0],invalid[1])).code==invalid[2],invalid[2])
	check(session.order(2,"party").code==&"wrong_controller","seat authority")
	check(session.order(4,"party").code==&"invalid_slot","seat bounds")
	check(session.order(0,"capture~id").code==&"invalid_group","reject malformed group")
	check(session.order(0,"no_such_unit").code==&"unknown_content","reject unknown")
	check(before==local.fingerprint() and session.next_sequence(0)==2,"invalid commands are inert")
	var rows=[[0,"party",-1,0],[0,"human_spearman",0,0],[0,"cancel_train",0,0],
		[0,"hero1",0,0],[0,"hero1",0,0],[0,"sword",0,0],[0,"worker_auto_toggle",0,0],
		[0,"focus_next",0,0],[0,"bad_id",0,0],[0,"cancel_train",99,0]]
	var codes=[]
	for row in rows:codes.append(session.order(row[0],row[1],row[2],row[3]).code)
	local.step()
	var results=peer.session.network_step(1,Protocol.decode(rows,peer.session))
	check(results.map(func(r):return r.code)==codes,"same codes from LAN and local")
	check(codes[0]==&"ok" and codes[3]==&"ok" and codes[4]!=&"ok" and codes[8]==&"unknown_content","success and failure")
	check(local.fingerprint()==peer.fingerprint() and local.teams[0].hero_cool==peer.teams[0].hero_cool,"same state")
	check(seen.any(func(r):return r[0]==&"human_shieldguard"),"legacy key normalized")
	check(session.order(0,"长枪兵").ok,"display name normalized")
	var seq=session.next_sequence(0)
	var order=Command.new("party",0,session.tick(),seq,{"x":-1})
	check(session.submit(order).ok,"valid sequence")
	check(session.submit(order).code==&"invalid_sequence","no replay")
	var old=local.turn
	session.advance_time(0.101)
	check(local.turn==old+2,"fixed step accumulation")
	for i in 150:local.step()
	check(seen.any(func(r):return r[3] and r[2]==&"ok"),"AI enters session")
	print("ROUTER ",seen.size()," submissions, ",failures," failures")
	quit(int(failures>0))
