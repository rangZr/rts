extends "res://game/app/controller.gd"
const Screen=preload("res://game/app/screen_state.gd")
## Map coordinates, zoom anchor and camera bounds.
const R=preload("res://game/rules.gd")

func mouse_world()->Vector2:
	return app.focus+(app.mouse-app.VIEW*0.5)/app.lens

func viewbox(extra:float)->Rect2:
	return Rect2(app.focus-app.VIEW*0.5/app.lens,app.VIEW/app.lens).grow(extra)

func view(p:Vector2,mag:float,snap=false):
	app.zoom_goal=clampf(mag,map_fit(),1.60)
	app.focus_goal=bounds(p,app.zoom_goal)
	if snap:
		app.focus=app.focus_goal
		app.lens=app.zoom_goal

func map_fit()->float:
	return 0.057 if app.world.meadow else app.MAP_FIT

func bounds(p:Vector2,z:float)->Vector2:
	if app.world.meadow:
		var lim=Vector2(maxf(0,4260-640/z),maxf(0,4450-360/z))
		if z<0.09:lim.y=maxf(620,lim.y)
		return p.clamp(-lim,lim)
	var mx=Vector2(maxf(0.0,2260-640/z),maxf(0.0,1670-360/z))
	return p.clamp(-mx,mx)

func zoom(scale_by:float):
	if app.screen!=Screen.BATTLE or app.modal!="":return
	if app.ui.blocked(app.mouse):return
	var z=clampf(app.zoom_goal*scale_by,map_fit(),1.6)
	var anchor=app.focus_goal+(app.mouse-app.VIEW*0.5)/app.zoom_goal
	view(anchor-(app.mouse-app.VIEW*0.5)/z,z)

func home_view()->Vector2:
	return app.world.bases[app.world.viewer]+Vector2(24*R.SIDES[app.world.viewer],40 if app.world.viewer<2 else 74)
