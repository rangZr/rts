@tool
extends "res://game/domain/world/map_grid.gd"
const Model=preload("res://game/domain/model/types.gd")
## One world cell equals one 64 px Tiny Swords tile. The same cells drive
## terrain, army paths, sight, the minimap and building collision.
const R=preload("res://game/rules.gd")
const RADIUS=202.0
const LINKS=[["merc",0,46],["watch",46,0],["relic",0,16],["fort",16,0]]
var water={}
var bridges={}
var roads={}
var cliffs={}
var forest={}
var decor=[]
var trees=[]
var posts=[]
var reserved={}
var soil={}
var paths=preload("pathfinder.gd").new()
var fog=preload("fog_state.gd").new(posts)
var rng=RandomNumberGenerator.new()
var post_cells={}
var map_seed:=749803

static func castle(i:int)->Vector2:
	return -R.VEC[i]*2816.0

func _init(map_seed:=749803):
	self.map_seed=map_seed if map_seed!=0 else 749803
	rng.seed=self.map_seed
	for i in 4:
		var d=-R.VEC[i]
		# Three roads from each settlement, and secondary woodland tracks.
		_track([Vector2(44,44),Vector2(39,40),Vector2(36,35),Vector2(31,31),Vector2(24,27),Vector2(19,21),Vector2(13,12),Vector2(6,6)],d)
		_track([Vector2(44,44),Vector2(38,45),Vector2(30,48),Vector2(17,45),Vector2(9,47),Vector2(0,46)],d)
		_track([Vector2(44,44),Vector2(45,36),Vector2(47,26),Vector2(43,19),Vector2(46,11),Vector2(46,0)],d)
		_track([Vector2(0,16),Vector2(8,15),Vector2(13,12),Vector2(16,6),Vector2(16,0)],d)
		_track([Vector2(0,30),Vector2(8,30),Vector2(17,32),Vector2(24,27)],d)
		_track([Vector2(30,0),Vector2(30,9),Vector2(27,15),Vector2(31,22),Vector2(31,31)],d)
		_track([Vector2(31,31),Vector2(36,26),Vector2(41,24),Vector2(46,21)],d)
	for y in range(-64,64):
		for x in range(-64,64):
			var c=Vector2i(x,y)
			var a=Vector2(x+0.5,y+0.5).abs()
			var crossing=(a.y>=28.0 and a.y<32.0) or (a.x>=28.0 and a.x<32.0)
			var span=maxf(a.x,a.y)
			var off=minf(a.x,a.y)
			var lake=Vector2(a.x/8.6,a.y/7.7).length() < 1.02+sin(a.x*0.89+a.y)*0.043
			var line=sin(span*0.27)*1.5+sin(span*0.52)*0.85
			var r=absf((x+0.5 if a.x<a.y else y+0.5)-line)
			var river=r<2.1+0.55*sin(span*0.5) and span>6 and absf(span-16)>4.8 and absf(span-46)>4.8
			var pond=(a-Vector2(52,57)).length()<3.7 or (a-Vector2(12,56)).length()<3.0
			if crossing and off<5.0:
				bridges[c]=1 if a.x<a.y else 2
			if span>=26 and span<=33 and off<6:river=off<3.0
			if lake or river or pond:
				water[c]=true
				if crossing and off<5.0 and not lake:bridges[c]=1 if a.x<a.y else 2
			var coat=sin(x*0.28)+sin(y*0.45+x*0.17)+sin((x-y)*0.13)
			soil[c]=4 if coat>1.05 else 1
	# Resource and neutral points use safe candidate slots after the water skeleton exists.
	for i in 4:
		var d=-R.VEC[i]
		_point("gold",_pick_slot(Vector2i(d*31.0),4))
	for k in LINKS:
		for signum in [-1,1]:_point(k[0],_pick_slot(Vector2i(k[1],k[2])*signum,3))
	# Additional neutral objectives keep the mid-map contest lively. Their
	# anchors mirror around the central lake, while _pick_slot() makes each
	# position seed-stable and avoids roads, water and existing sites.
	var extra_sites=[
		["gold",Vector2i(-38,-38)],["gold",Vector2i(38,38)],
		["merc",Vector2i(-43,24)],["merc",Vector2i(43,-24)],
		["watch",Vector2i(-38,8)],["watch",Vector2i(38,-8)],
		["relic",Vector2i(-24,42)],["relic",Vector2i(24,-42)],
		["fort",Vector2i(-38,16)],["fort",Vector2i(38,-16)]]
	for extra in extra_sites:
		_point(extra[0],_pick_slot(extra[1],4))
	for i in 4:
		var d=-R.VEC[i]
		for a in [[13,38,7,3],[25,39,4,3],[39,10,4,5],[58,28,3,7],[21,54,6,3],[54,12,5,4],[10,23,3,2],[25,8,2,3],[52,48,2,4]]:
			_ridge(Vector2(a[0],a[1])*d,Vector2(a[2],a[3]))
		for pair in [[19,17,4],[12,9,2],[24,20,4],[18,26,3],[34,15,5],[9,36,4],[30,43,3],[55,42,4],[40,54,5],[38,32,3],[32,54,4],[54,32,4],[23,33,3],[54,6,3],[5,56,3],[38,5,3],[6,6,2],[7,21,2],[32,25,3],[22,46,2]]:
			_copse(Vector2(pair[0],pair[1])*d,pair[2])
	# A small set of candidate groves is shuffled by the match seed. Roads and protected areas remain clear.
	var grove_slots=[Vector2i(-38,-34),Vector2i(-28,-42),Vector2i(-16,-38),Vector2i(18,-40),Vector2i(31,-35),Vector2i(42,-22),Vector2i(-44,22),Vector2i(-33,35),Vector2i(-18,42),Vector2i(17,38),Vector2i(32,33),Vector2i(44,20)]
	for i in 6:
		var slot=grove_slots[rng.randi_range(0,grove_slots.size()-1)]
		_copse(Vector2(slot),rng.randi_range(1,3))
	for y in range(-64,64):
		for x in range(-64,64):
			var c=Vector2i(x,y)
			var p=center(c)
			var edge=maxi(abs(x),abs(y))
			if edge>=61 and not water.has(c) and rng.randf()<0.70:_tree(c)
			paths.configure_cell(c,not land(c) or forest.has(c) or cliffs.has(c) or reserved.has(c),roads.has(c))
			if not water.has(c) and not bridges.has(c) and not roads.has(c) and not cliffs.has(c) and not forest.has(c) and rng.randf()<0.105:
				decor.append([p+Vector2(rng.randf_range(-16,16),rng.randf_range(-16,16)),rng.randi_range(0,9)])

func _track(points:Array,mirror:Vector2):
	for j in range(1,points.size()):
		var a=points[j-1]*mirror
		var b=points[j]*mirror
		for n in ceili(a.distance_to(b)*3):
			var p=a.move_toward(b,n/3.0)
			var root=Vector2i(p.floor())
			for i in range(-2,3):
				for h in range(-2,3):
					var q=root+Vector2i(i,h)
					var near=(Vector2(q)+Vector2(0.5,0.5)).distance_to(p)
					if near<1.18:roads[q]=true

func _point(k:String,p:Vector2):
	var base=Vector2i(p)
	post_cells[base]=true
	var guard_level=1 if k=="gold" else (2 if k in ["merc","watch","relic","fort"] else 3)
	var guard_count=0 if k=="gold" else 2+guard_level
	var r:=Model.Objective.new()
	r.kind=k
	r.p=p*64
	r.id=-100-posts.size()
	r.team=-1
	r.progress=0.0
	r.contender=-1
	r.units=0
	r.contested=false
	r.reward=0.0
	r.charge=0.0
	r.poi=true
	r.guard_level=guard_level
	r.guards_left=guard_count
	r.guard_hp=guard_count*(64+guard_level*14)
	r.cleanup=0.0
	r.discovered=false
	posts.append(r)
	for x in [-1,0]:
		for y in [-1,0]:reserved[Vector2i(p)+Vector2i(x,y)]=true

func _pick_slot(anchor:Vector2i,radius:int)->Vector2:
	var offsets=[Vector2i.ZERO]
	for i in 20:offsets.append(Vector2i(rng.randi_range(-radius,radius),rng.randi_range(-radius,radius)))
	for off in offsets:
		var q=anchor+off
		if not REGION.has_point(q) or water.has(q) or bridges.has(q) or roads.has(q) or post_cells.has(q):continue
		if q.length()<13 or q.length()>61:continue
		post_cells[q]=true
		return Vector2(q)
	post_cells[anchor]=true
	return Vector2(anchor)

func _protected(c:Vector2i)->bool:
	var a=(Vector2(c)+Vector2(0.5,0.5)).abs()
	if (a-Vector2(44,44)).length()<10.5 or a.length()<11.0:return true
	for post in posts:
		if post.p.distance_squared_to(center(c))<pow(64*4.6,2):return true
	return false

func _ridge(p:Vector2,dim:Vector2):
	for x in range(-int(dim.x),int(dim.x)):
		for y in range(-int(dim.y),int(dim.y)):
			var c=Vector2i(p)+Vector2i(x,y)
			if not REGION.has_point(c) or roads.has(c) or water.has(c) or bridges.has(c) or _protected(c):continue
			if ((Vector2(x,y)+Vector2(0.5,0.5))/dim).length()>1.03:continue
			cliffs[c]=true

func _tree(c:Vector2i):
	if forest.has(c) or water.has(c) or cliffs.has(c):return
	forest[c]=true
	var style=rng.randi_range(1,9)
	var tree:=Model.Site.new()
	tree.p=center(c)+Vector2(rng.randf_range(-13,13),rng.randf_range(-11,11))
	tree.kind="tree"
	tree.style=style if style<=4 else (1 if style<=8 else 2)
	trees.append(tree)

func _copse(p:Vector2,r:int):
	for i in range(-r,r+1):
		for j in range(-r,r+1):
			var c=Vector2i(p)+Vector2i(i,j)
			if not REGION.has_point(c) or roads.has(c) or bridges.has(c) or _protected(c):continue
			if (Vector2(i,j)+Vector2(0.5,0.5)).length()<r*rng.randf_range(0.74,1.18) and rng.randf()<0.88:_tree(c)

# Navigation uses corner-safe diagonals. Seal single-cell pockets in the groves
# once after placing starting buildings, so groups cannot choose unreachable slots.
func seal_pockets(start:Vector2):
	paths.seal_pockets(start,_tree)

func land(c:Vector2i)->bool:
	return REGION.has_point(c) and (not water.has(c) or bridges.has(c))

func shore(c:Vector2i)->bool:
	for d in DIRS:
		if water.has(c+d):return true
	return false

func find_post(id:int):
	var i=-id-100
	return posts[i] if i>=0 and i<posts.size() else null

func closest_post(p:Vector2,limit:=INF):
	var best=null
	for s in posts:
		var d=p.distance_to(s.p)
		if d<limit:
			limit=d
			best=s
	return best
