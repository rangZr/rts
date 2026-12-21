@tool
extends "res://game/domain/world/map_grid.gd"
const Model=preload("res://game/domain/model/types.gd")
var seen:=PackedByteArray()
var current:=PackedByteArray()
var explored_frame:=-1
var stamps={}
var no_fog:=false
var posts:Array

func _init(sites:Array):
	posts=sites
	seen.resize(128*128)
	current.resize(128*128)

func visible(p:Vector2)->bool:
	if no_fog:return true
	var c=tile(p)
	return REGION.has_point(c) and current[(c.y+64)*128+c.x+64]>0

func ever_seen(p:Vector2)->bool:
	if no_fog:return true
	var c=tile(p)
	return REGION.has_point(c) and seen[(c.y+64)*128+c.x+64]>0

func _reveal(p:Vector2,r:int):
	var c=tile(p)
	if not stamps.has(r):
		var offsets=[]
		for j in range(-r,r+1):
			var d=floori(sqrt(float(r*r-j*j)))
			offsets.append([j,d])
		stamps[r]=offsets
	for line in stamps[r]:
		var y=c.y+64+line[0]
		if y<0 or y>=128:continue
		var id=y*128+c.x+64
		for idx in range(maxi(y*128,id-line[1]),mini((y+1)*128,id+line[1]+1)):
			current[idx]=255
			seen[idx]=110

func reveal(t:Model.Team,night:bool,frame:int):
	if explored_frame==frame:return
	current.fill(0)
	_reveal(Vector2.ZERO,10)
	var loss=1 if night else 0
	for b in t.buildings:
		var radius={"hall":15,"beacon":16,"guard":9,"bolt":8}.get(b.kind,6)
		_reveal(b.p,radius-loss)
	for u in t.people:
		if u.away or u.safe:continue
		_reveal(u.p,(10 if u.kind=="lord" else (4 if u.kind=="worker" else 7))-loss)
	for s in posts:
		if s.team==t.id:_reveal(s.p,18 if s.kind=="watch" else 8)
	explored_frame=frame
