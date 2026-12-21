extends RefCounted
## Only wire syntax belongs here. Game actions are validated by CommandRouter.
const VERSION="TIDE4"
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
