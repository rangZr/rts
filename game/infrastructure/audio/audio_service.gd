extends Node
var silent:=false
var music:AudioStreamPlayer
var channels:Array=[]
var playing:=""
var on:=true
var bank={}
var music_on:=true

func _ready():
	silent=DisplayServer.get_name()=="headless"
	if silent:return
	music=$Music
	for i in 9:
		var a=AudioStreamPlayer.new()
		add_child(a)
		channels.append(a)
	for key in ["alarm","blast","boat","build","charge","coin","crash","error","finish","loss","select","spark","win","harbour","last_wave"]:
		bank[key]=load("res://art/sound/"+key+".wav")

func track(key:String):
	if silent:return
	if not on or not music_on or key=="":
		music.stop()
		playing=""
		return
	if playing==key and music.playing:return
	playing=key
	music.stop()
	music.stream=bank[key]
	music.volume_db=-16.0 if key=="harbour" else -14.0
	music.play()

func fx(key:String):
	if silent or not on or not bank.has(key):return
	for a in channels:
		if a.playing:continue
		a.stream=bank[key]
		a.volume_db=-9.2 if key in ["win","loss","blast","spark"] else (-20.0 if key=="select" else -14.0)
		a.play()
		return

func toggle():
	on=not on
	if silent:return
	if not on:
		music.stop()
		for a in channels:a.stop()
	else:fx("coin")
