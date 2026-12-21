extends SceneTree
const Game=preload("res://game/match.gd")
var failures=0
var checks=0
func check(ok:bool,msg:String):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",msg)
func _initialize():
 var a=Game.new(0,17,0)
 var b=Game.new(0,17,0)
 var c=Game.new(0,18,0)
 check(a.field.map_seed==b.field.map_seed,"same seed recorded")
 check(a.posts[0].p==b.posts[0].p,"same seed site layout")
 check(a.field.trees.size()==b.field.trees.size(),"same seed tree count")
 check(a.posts[0].p!=c.posts[0].p or a.field.trees.size()!=c.field.trees.size(),"different seed changes dressing")
 var t=a.teams[0]
 var tiles=[]
 for y in range(-5,5):
  var candidate=a.construction.wall_tiles(Vector2i(-2,y),Vector2i(1,y))
  if a.construction.check_wall(t,candidate)=="":
   tiles=candidate
   break
 check(tiles.size()==4,"find legal four-cell wall")
 var res=t.res.duplicate()
 check(a.construction.build_wall(t,tiles)=="","build dragged wall")
 check(t.buildings.size()==10,"four wall cells added")
 check(t.res[1]==res[1]-12 and t.res[2]==res[2]-4,"wall cost per cell")
 for tile in tiles:
  var w=t.occupied[tile]
  check(w.kind=="wall" and w.build<1.0 and a.field.paths.open_tile(a.absolute(0,tile)),"wall starts as construction site "+str(tile))
 # AoE-style workflow: a wall foundation can be changed into a gate while a
 # farmer is still assigned to it, and the same construction job completes.
 var pending=b.teams[0]
 check(b.construction.build_wall(pending,tiles)=="","build second dragged wall")
 var pending_gate=pending.occupied[tiles[1]]
 check(b.construction.make_gate(pending,pending_gate)=="","convert unfinished wall to gate")
 check(pending_gate.gate and pending_gate.build<1.0,"unfinished gate keeps construction state")
 for tick in 500:b.step()
 check(pending_gate.build>=1.0 and pending_gate.gate,"unfinished gate completes as gate")
 for tick in 500:a.step()
 for tile in tiles:
  var w=t.occupied[tile]
  check(w.build>=1.0 and not a.field.paths.open_tile(a.absolute(0,tile)),"finished wall blocks cell "+str(tile))
 var gate=t.occupied[tiles[1]]
 var before=t.res.duplicate()
 check(a.construction.make_gate(t,gate)=="","convert wall to gate")
 check(gate.gate and gate.open and a.field.paths.open_tile(a.absolute(0,gate.tile)),"open gate passage")
 var enemy_cell=a.absolute(0,gate.tile)-Vector2i(a.teams[1].base/64.0)
 check(not a.movement.walkable(a.teams[1],enemy_cell),"enemy cannot use open gate")
 check(t.res[1]==before[1]-2 and t.res[2]==before[2]-1,"gate conversion cost")
 a.construction.toggle_gate(t,gate)
 check(not gate.open and not a.field.paths.open_tile(a.absolute(0,gate.tile)),"closed gate blocks")
 a.construction.toggle_gate_auto(t,gate)
 check(gate.open and gate.auto_gate and a.field.paths.open_tile(a.absolute(0,gate.tile)),"auto gate reopens")
 for i in 100:a.step()
 check(not gate.open and not a.field.paths.open_tile(a.absolute(0,gate.tile)),"auto gate closes after passage")
 print("WALLS ",checks," checks, ",failures," failures")
 quit(0 if failures==0 else 1)
