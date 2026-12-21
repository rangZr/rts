extends RefCounted
## Bounded TCP line framing. No simulation or game command knowledge.
const Protocol=preload("protocol.gd")
var server:TCPServer
var links:Dictionary={}
var heart:=0.0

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

func listen(ip:String,port:int)->bool:
	server=TCPServer.new()
	return private_ip(ip) and server.listen(port,ip)==OK

func connect_peer(ip:String,port:int)->bool:
	var socket=StreamPeerTCP.new()
	if socket.connect_to_host(ip,port)!=OK:return false
	links[0]=_peer(socket)
	return true

func close():
	for p in links.values():p.conn.disconnect_from_host()
	links.clear()
	stop_accepting()
	server=null
	heart=0

func stop_accepting():
	if server!=null and server.is_listening():server.stop()

func drop(id:int):
	links[id].conn.disconnect_from_host()
	links.erase(id)

func send(p:Dictionary,line:String)->bool:
	if p.bad or p.conn.get_status()!=StreamPeerTCP.STATUS_CONNECTED:return false
	var data=(line+"\n").to_ascii_buffer()
	var sent=p.conn.put_partial_data(data)
	if sent[0]!=OK or sent[1]!=data.size():p.bad=true
	return not p.bad

func broadcast(s:String):
	for p in links.values():
		if p.joined:send(p,s)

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

func poll(dt:float,host:bool,lobby:bool,receive:Callable,disconnected:Callable):
	if host and lobby:_accept()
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
			drop(id)
			disconnected.call(id)
			continue
		if online==StreamPeerTCP.STATUS_CONNECTING:continue
		if not host and not p.hello:
			conn.set_no_delay(true)
			send(p,Protocol.VERSION)
			p.hello=true
		if ping and p.joined:send(p,Protocol.PING)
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
			receive.call(id,p,p.buffer.left(pos))
			p.buffer=p.buffer.substr(pos+1)
			p.silence=0.0
			pos=p.buffer.find("\n")
		if p.buffer.length()>22000:p.bad=true
