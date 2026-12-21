extends RefCounted
## Persistent user options, independent of the current scene and match.
const PATH="user://last_tide.cfg"

static func load_options()->Dictionary:
	var cfg=ConfigFile.new()
	if cfg.load(PATH)!=OK:return {}
	return {
		"on":cfg.get_value("audio","all",true),
		"music_on":cfg.get_value("audio","music",true),
		"edge_scroll":cfg.get_value("hud","edge_scroll",true),
		"show_info":cfg.get_value("hud","guide",true),
		"tooltips":cfg.get_value("hud","tooltips",true),
	}

static func save_options(options:Dictionary)->Error:
	var cfg=ConfigFile.new()
	cfg.set_value("audio","all",options.on)
	cfg.set_value("audio","music",options.music_on)
	cfg.set_value("hud","edge_scroll",options.edge_scroll)
	cfg.set_value("hud","guide",options.show_info)
	cfg.set_value("hud","tooltips",options.tooltips)
	return cfg.save(PATH)
