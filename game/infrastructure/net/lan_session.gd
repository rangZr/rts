extends RefCounted
## Opt-in LAN room. The host alone orders input events and advances the 20 Hz clock.
## A peer can submit actions for its assigned seat only. No object deserialization.
const PORT=24931
const Protocol=preload("res://game/infrastructure/net/protocol.gd")
const VERSION=Protocol.VERSION
var map_id:=0
var host:=false
var status:="offline"
var problem:=""
var slot:=0
var mask:=1
var mode:=0
var seed_value:=0
var ip:=""
const Transport=preload("tcp_transport.gd")
var transport=Transport.new()
var queue:Array=[]
var pending:Array=[]
var tick:=0
var mode_selected:=0
var race_select:=0

static func private_ip(addr:String)->bool:
	return Transport.private_ip(addr)

static func addresses()->Array:
	return Transport.addresses()

func create(addr:String="",port:int=PORT)->bool:
	close()
	ip=addr if addr!="" else addresses()[0]
	if not transport.listen(ip,port):
		fail("无法创建房间，请检查本机地址或端口占用")
		return false
	host=true
	status="lobby"
	return true

func join(addr:String,port:int=PORT)->bool:
	close()
	ip=addr.strip_edges()
	if not private_ip(ip):
		fail("输入局域网内房主的 IPv4 地址")
		return false
	if not transport.connect_peer(ip,port):
		fail("未找到房间，请检查地址")
		return false
	status="connecting"
	return true

func close():
	transport.close()
	mask=1
	slot=0
	host=false
	seed_value=0
	race_select=0
	tick=0
	queue.clear()
	pending.clear()
	status="offline"
	problem=""

func fail(msg:String):
	close()
	problem=msg

func _lobby():
	for id in transport.links:
		if transport.links[id].joined:transport.send(transport.links[id],Protocol.lobby(id,mask,mode_selected,map_id,race_select))

func select_mode(v:int):
	if not host or status!="lobby":return
	mode_selected=clampi(v,0,2)
	_lobby()

func begin(variant:int,fixed_seed:=0):
	if not host or status!="lobby":return
	seed_value=fixed_seed if fixed_seed!=0 else int(Time.get_unix_time_from_system()*1000)
	mode=clampi(variant,0,2)
	tick=0
	queue.clear()
	transport.stop_accepting()
	for p in transport.links.values():
		if not p.joined:p.bad=true
	transport.broadcast(Protocol.start(mode,seed_value,mask,map_id,race_select))
	status="starting"

func _drop(id:int):
	if not host:
		fail("与房主断开，请确认双方版本和局域网连接")
		return
	mask&=~(1<<id)
	if status=="lobby":_lobby()

## Delivery only. The host's STEP will resolve the action on every peer.
func issue(k:String,x:int=0,y:int=0)->bool:
	if status!="playing" or not Protocol.valid_token(k):return false
	if host:return _queue(slot,k,x,y)
	if not transport.links.has(0):return false
	return transport.send(transport.links[0],Protocol.ask(k,x,y))

func _queue(id:int,k:String,x:int,y:int)->bool:
	if not Protocol.valid_token(k) or x < -1000000 or y < -1000000 or x>1000000 or y>1000000:return false
	var n=0
	for v in queue:
		if v[0]==id:n+=1
	if n>=8:return false
	queue.append([id,k,x,y])
	return true

func _receive(id:int,p:Dictionary,line:String):
	var frame=Protocol.parse(line)
	var type=frame.get("type","")
	if type==Protocol.PING:return
	if host:
		if not p.joined:
			if type!=VERSION or status!="lobby":
				p.bad=true
				return
			p.joined=true
			mask|=1<<id
			_lobby()
		elif status=="playing" and type=="ASK":
			_queue(id,frame.key,frame.x,frame.y)
		return
	match type:
		"LOBBY":
			if status not in ["lobby","connecting"]:return
			slot=frame.slot
			mask=frame.mask
			mode_selected=frame.mode
			map_id=0
			race_select=frame.race
			p.joined=true
			status="lobby"
		"START":
			if status!="lobby":return
			mode=frame.mode
			seed_value=frame.seed_value
			mask=frame.mask
			map_id=0
			race_select=frame.race
			status="starting"
		"STEP":
			if status not in ["starting","playing"]:return
			if frame.tick!=tick+1 or pending.size()>=240:
				p.bad=true
				return
			pending.append([frame.mask,frame.batch,frame.verify])
			tick+=1

func poll(dt:float):
	if status!="offline":transport.poll(dt,host,status=="lobby",_receive,_drop)

func advance(game):
	if status!="playing" or game.winner>=0:return
	if host:
		tick+=1
		game.session.network_step(mask,Protocol.decode(queue,game.session))
		var verify=game.fingerprint() if tick%40==0 or game.winner>=0 else -1
		transport.broadcast(Protocol.step(tick,mask,verify,queue))
		queue.clear()
	else:
		for j in mini(12,pending.size()):
			var data=pending.pop_front()
			mask=data[0]
			game.session.network_step(mask,Protocol.decode(data[1],game.session))
			if data[2]!=-1 and data[2]!=game.fingerprint():
				fail("战局不同步，请使用相同版本重新开局")
				return
