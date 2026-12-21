extends SceneTree
const Audio=preload("res://game/infrastructure/audio/audio_service.gd")

func _initialize():run.call_deferred()

func run():
	var service=Audio.new()
	root.add_child(service)
	service.track("harbour")
	service.fx("select")
	service.toggle()
	var silent=service.silent and not service.on
	service.toggle()
	service.music_on=false
	service.track("last_wave")
	silent=silent and service.on and not service.music_on and service.music==null
	silent=silent and service.playing=="" and service.bank.is_empty() and service.channels.is_empty()
	silent=silent and service.get_child_count()==0
	service.free()
	print("HEADLESS AUDIO no streams, channels, or playback ",silent)
	quit(int(not silent))
