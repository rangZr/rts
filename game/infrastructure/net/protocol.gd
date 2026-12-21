extends RefCounted
## Only wire syntax belongs here. Game actions are validated by CommandRouter.
const VERSION="TIDE4"
const PING="PING"
const Command=preload("res://game/application/battle_command.gd")

static func valid_token(token: String) -> bool:
	if token.is_empty() or token.length()>640: return false
	for c in token.to_utf8_buffer():
		if c<=32 or c>126: return false
	return true

static func decode(frame: Array, session) -> Array:
	var commands=[]
	var offsets={}
	for row in frame:
		var slot: int=row[0]
		var offset: int=offsets.get(slot,0)
		commands.append(Command.new(row[1],slot,session.tick(),session.next_sequence(slot)+offset,
			{"x":row[2],"y":row[3]}))
		offsets[slot]=offset+1
	return commands

static func lobby(slot:int,mask:int,mode:int,map_id:int,race:int)->String:
	return "LOBBY %d %d %d %d %d"%[slot,mask,mode,map_id,race]

static func start(mode:int,seed_value:int,mask:int,map_id:int,race:int)->String:
	return "START %d %d %d %d %d"%[mode,seed_value,mask,map_id,race]

static func ask(token:String,x:int,y:int)->String:
	return "ASK %s %d %d"%[token,x,y]

static func step(tick:int,mask:int,verify:int,queue:Array)->String:
	var line="STEP %d %d %d"%[tick,mask,verify]
	for action in queue:line+=" %d %s %d %d"%action
	return line

static func parse(line:String)->Dictionary:
	var v=line.split(" ",false)
	var n=v.size()
	if n==0 or v[0]==PING:return {"type":PING}
	if line==VERSION:return {"type":VERSION}
	match v[0]:
		"ASK":
			if n==4 and v[2].is_valid_int() and v[3].is_valid_int():
				return {"type":"ASK","key":v[1],"x":int(v[2]),"y":int(v[3])}
		"LOBBY":
			if n==6:
				return {"type":"LOBBY","slot":clampi(int(v[1]),1,3),"mask":clampi(int(v[2]),1,15),
					"mode":clampi(int(v[3]),0,2),"race":clampi(int(v[5]),0,3)}
		"START":
			if n==6:
				return {"type":"START","mode":clampi(int(v[1]),0,2),"seed_value":int(v[2]),
					"mask":clampi(int(v[3]),1,15),"race":clampi(int(v[5]),0,3)}
		"STEP":
			if n<4 or n>132 or (n-4)%4!=0:return {}
			var batch=[]
			for i in range(4,n,4):
				if not valid_token(v[i+1]):continue
				batch.append([clampi(int(v[i]),0,3),v[i+1],clampi(int(v[i+2]),-1000000,1000000),clampi(int(v[i+3]),-1000000,1000000)])
			return {"type":"STEP","tick":int(v[1]),"mask":clampi(int(v[2]),1,15),
				"verify":int(v[3]),"batch":batch}
	return {}
