extends RefCounted
## Opt-in LAN room. The host alone orders input events and advances the 20 Hz clock.
## A peer can submit actions for its assigned seat only. No object deserialization.
const PORT=24931
const VERSION="TIDE4"
var map_id:=0
const R=preload("res://game/rules.gd")
var host:=false
var status:="offline"
var problem:=""
var slot:=0
var mask:=1
var mode:=0
var seed_value:=0
var ip:=""
var server:TCPServer
var links:Dictionary={}
var queue:Array=[]
var pending:Array=[]
var heart:=0.0
var tick:=0
var mode_selected:=0
var race_select:=0

static func private_ip(addr:String)->bool:
	if not addr.is_valid_ip_address() or addr.contains(":"):return false
	var a=addr.split(".")
	return a.size()==4 and (a[0]=="10" or a[0]=="127" or (a[0]=="192" and a[1]=="168") or (a[0]=="172" and int(a[1])>=16 and int(a[1])<=31))

static func addresses()->Array:
	var out=[]
	for a in IP.get_local_addresses():
		if private_ip(a) and not a.begins_with("127."):out.append(a)
	if out.is_empty():out.append("127.0.0.1")
	return out

func _peer(stream:StreamPeerTCP)->Dictionary:
	return {"conn":stream,"buffer":"","silence":0.0,"joined":false,"hello":false,"bad":false}

func create(addr:String="",port:int=PORT)->bool:
	close()
	server=TCPServer.new()
	ip=addr if addr!="" else addresses()[0]
	if not private_ip(ip) or server.listen(port,ip)!=OK:
		fail("无法创建房间，请检查本机地址或端口占用")
		return false
	host=true
	status="lobby"
	return true

func join(addr:String,port:int=PORT)->bool:
	close()
	ip=addr.strip_edges()
	var socket=StreamPeerTCP.new()
	if not private_ip(ip):
		fail("输入局域网内房主的 IPv4 地址")
		return false
	if socket.connect_to_host(ip,port)!=OK:
		fail("未找到房间，请检查地址")
		return false
	links[0]=_peer(socket)
	status="connecting"
	return true

func close():
	for p in links.values():p.conn.disconnect_from_host()
	links.clear()
	if server!=null and server.is_listening():server.stop()
	server=null
	mask=1
	slot=0
	host=false
	seed_value=0
	race_select=0
	tick=0
	queue.clear()
	pending.clear()
	status="offline"
	heart=0
	problem=""

func fail(msg:String):
	close()
	problem=msg

func _send(p:Dictionary,line:String):
	if p.bad or p.conn.get_status()!=StreamPeerTCP.STATUS_CONNECTED:return
	var data=(line+"\n").to_ascii_buffer()
	var sent=p.conn.put_partial_data(data)
	if sent[0]!=OK or sent[1]!=data.size():p.bad=true

func _broadcast(s:String):
	for p in links.values():
		if p.joined:_send(p,s)

func _lobby():
	for id in links:
		if links[id].joined:_send(links[id],"LOBBY %d %d %d %d %d"%[id,mask,mode_selected,map_id,race_select])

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
	server.stop()
	for p in links.values():
		if not p.joined:p.bad=true
	_broadcast("START %d %d %d %d %d"%[mode,seed_value,mask,map_id,race_select])
	status="starting"

func _accept():
	while server.is_connection_available():
		var conn=server.take_connection()
		conn.set_no_delay(true)
		var id=1
		while id<4 and links.has(id):id+=1
		if id>3 or not private_ip(conn.get_connected_host()):
			conn.disconnect_from_host()
			continue
		links[id]=_peer(conn)

func _drop(id:int):
	var p=links[id]
	p.conn.disconnect_from_host()
	links.erase(id)
	if not host:
		fail("与房主断开，请确认双方版本和局域网连接")
		return
	mask&=~(1<<id)
	if status=="lobby":_lobby()

func _valid(k:String)->bool:
	if k.contains("~"):
		var v=k.split("~")
		if v[0]=="wall":
			if v.size()!=5:return false
			for i in range(1,5):
				if not v[i].is_valid_int() or v[i].length()>8:return false
			return true
		if v.size()>65 or not v[0] in preload("res://game/tactics.gd").OPS:return false
		for i in range(1,v.size()):
			if not v[i].is_valid_int() or v[i].length()>8:return false
		return true
	return k=="outpost" or k in ["move","go","party"] or k in R.COMMAND or k in R.ALL_LANDMARK_KEYS or k in R.HUMAN_V2_KEYS or k in R.DECK[0] or k in R.DECK[1] or k in R.DECK[2] or k in R.DECK[3]

func issue(k:String,x:int=0,y:int=0):
	if status!="playing" or not _valid(k):return
	if host:_queue(slot,k,x,y)
	elif links.has(0):_send(links[0],"ASK %s %d %d"%[k,x,y])

func _queue(id:int,k:String,x:int,y:int):
	if not _valid(k) or x < -1000000 or y < -1000000 or x>1000000 or y>1000000:return
	var n=0
	for v in queue:
		if v[0]==id:n+=1
	if n<8:queue.append([id,k,x,y])

func _receive(id:int,p:Dictionary,line:String):
	var v=line.split(" ",false)
	var n=v.size()
	if n==0 or v[0]=="PING":return
	if host:
		if not p.joined:
			if line!=VERSION or status!="lobby":
				p.bad=true
				return
			p.joined=true
			mask|=1<<id
			_lobby()
		elif status=="playing" and v[0]=="ASK" and n==4 and v[2].is_valid_int() and v[3].is_valid_int():
			_queue(id,v[1],int(v[2]),int(v[3]))
		return
	match v[0]:
		"LOBBY":
			if n!=6 or status not in ["lobby","connecting"]:return
			slot=clampi(int(v[1]),1,3)
			mask=clampi(int(v[2]),1,15)
			mode_selected=clampi(int(v[3]),0,2)
			map_id=0
			race_select=clampi(int(v[5]),0,3)
			p.joined=true
			status="lobby"
		"START":
			if n!=6 or status!="lobby":return
			mode=clampi(int(v[1]),0,2)
			seed_value=int(v[2])
			mask=clampi(int(v[3]),1,15)
			map_id=0
			race_select=clampi(int(v[5]),0,3)
			status="starting"
		"STEP":
			if n<4 or n>132 or (n-4)%4!=0 or status not in ["starting","playing"]:return
			if int(v[1])!=tick+1 or pending.size()>=240:
				p.bad=true
				return
			var batch=[]
			for i in range(4,n,4):
				if not _valid(v[i+1]):continue
				batch.append([clampi(int(v[i]),0,3),v[i+1],clampi(int(v[i+2]),-1000000,1000000),clampi(int(v[i+3]),-1000000,1000000)])
			pending.append([clampi(int(v[2]),1,15),batch,int(v[3])])
			tick+=1

func poll(dt:float):
	if status=="offline":return
	if host and status=="lobby":_accept()
	heart+=dt
	var ping=heart>1
	if ping:heart=0
	for id in links.keys():
		var p=links[id]
		var conn:StreamPeerTCP=p.conn
		conn.poll()
		p.silence+=dt
		var online=conn.get_status()
		if p.bad or online not in [StreamPeerTCP.STATUS_CONNECTED,StreamPeerTCP.STATUS_CONNECTING] or p.silence>(12.0 if p.joined else 5.0):
			_drop(id)
			continue
		if online==StreamPeerTCP.STATUS_CONNECTING:continue
		if not host and not p.hello:
			conn.set_no_delay(true)
			_send(p,VERSION)
			p.hello=true
		if ping and p.joined:_send(p,"PING")
		var size=conn.get_available_bytes()
		if size<=0:continue
		if size>32768:
			p.bad=true
			continue
		var data=conn.get_data(size)
		if data[0]!=OK:
			p.bad=true
			continue
		p.buffer+=data[1].get_string_from_ascii()
		var pos=p.buffer.find("\n")
		var count=0
		while pos>=0 and not p.bad:
			count+=1
			if pos>22000 or count>(48 if host else 256):
				p.bad=true
				break
			_receive(id,p,p.buffer.left(pos))
			p.buffer=p.buffer.substr(pos+1)
			p.silence=0.0
			pos=p.buffer.find("\n")
		if p.buffer.length()>22000:p.bad=true

func advance(game):
	if status!="playing" or game.winner>=0:return
	if host:
		tick+=1
		game.network_step(mask,queue)
		var verify=game.fingerprint() if tick%40==0 or game.winner>=0 else -1
		var line="STEP %d %d %d"%[tick,mask,verify]
		for action in queue:line+=" %d %s %d %d"%action
		_broadcast(line)
		queue.clear()
	else:
		for j in mini(12,pending.size()):
			var data=pending.pop_front()
			mask=data[0]
			game.network_step(mask,data[1])
			if data[2]!=-1 and data[2]!=game.fingerprint():
				fail("战局不同步，请使用相同版本重新开局")
				return
