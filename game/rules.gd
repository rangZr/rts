@tool
extends RefCounted
## Shared design data. Costs are always [coin, timber, ore, food].
const STEP := 0.05
const HOME := [Vector2(-864,512),Vector2(864,512),Vector2(864,-512),Vector2(-864,-512)]
const LORDS := ["蓝湾","赤帆","金穗","紫礁"]
const Catalog=preload("res://game/content/catalog.gd")
const Labels=preload("res://game/content/text/world_zh.gd")
static var RACE_NAMES: Array
static var RACE_LORDS: Array
static var RACE_SHORT: Array
static var RACE_TINT: Array
static var RACE_PASSIVE: Array
static var TROOPS: Array=[]
static var SKILLS: Array=[]
static var NAME: Dictionary
static var TIP: Dictionary
const TINT := [Color("79ccff"),Color("ff7c69"),Color("ffd662"),Color("df9cff")]
const FLAG := [Color("3480dd"),Color("d54c42"),Color("ebaa2f"),Color("9055d2")]
const RESOURCE := ["金币","木材","矿石","粮食"]
const MAPS:=["翠绿王境"]
const STANCES:=["主动进攻","区域防守","坚守位置"]
const BENEFIT:={"gold":"每 6 秒获得 5 金币与 3 矿石","merc":"每 42 秒增援一名士兵","watch":"提供 18 格范围的视野","relic":"法力回复每秒额外增加 1 点","fort":"自动射击附近的敌军"}
const GRASS_TIP:={"market":"商人往返市场和主城赚取金币。可用木材换取金币。","sword":"攻防均衡的前排步兵，适合守家、占点或掩护弓手。","monk":"需要学院。攻击时能治疗附近一名友军。","raider":"移动迅速，适合抢占据点和突袭敌方建筑。","navy":"每级提升军队伤害 20%，上限三级。"}
const MODES := ["领主速战","长战","终焉练习"]
const PHASE := ["苏醒","侵袭","狂暴","终焉"]
const LABELS := ["经济建筑","军事建筑","军队","科技","地标"]
const WORK := ["wood","mine","farm","market"]
const WORKER_NAMES := ["农民","树灵","蛮匠","魂奴"]
const ACTION_COST := {"trade":[0,12,0,0],"repair":[2,3,0,0],"soulmist":[0,0,0,0],"crown":[18,20,10,0]}
const PERSON := {"sword":"warrior","bow":"archer","spear":"lancer","monk":"monk","mage":"monk","raider":"warrior"}
const COAST := [6,8,9,10,10,10,10,10,9,9,8,6]
const SIDES := [1,-1,-1,1]
const VERTICAL := [-1,-1,1,1]
const VEC := [Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1),Vector2(1,1)]

static func _static_init():
	RACE_NAMES=Catalog.RACES.map(func(r):return r.name)
	RACE_LORDS=Catalog.RACES.map(func(r):return Catalog.get_hero_def(r.hero).name)
	RACE_SHORT=Catalog.RACES.map(func(r):return r.short_description)
	RACE_TINT=Catalog.RACES.map(func(r):return Color(r.tint))
	RACE_PASSIVE=Catalog.RACES.map(func(r):return r.passive_description)
	NAME=Labels.NAMES.duplicate()
	TIP=Labels.TIPS.duplicate()
	for group in Catalog.groups.values():
		for entry in group:NAME[entry.id]=entry.name
	for b in Catalog.groups.buildings:TIP[b.id]=b.description
	for u in Catalog.groups.units:
		if u.playable and not TROOPS.has(u.mechanic):TROOPS.append(u.mechanic)
	for tech in Catalog.groups.techs:
		if tech.classic:SKILLS.append(tech.id)
	for table in [RACE_NAMES,RACE_LORDS,RACE_SHORT,RACE_TINT,RACE_PASSIVE,NAME,TIP,TROOPS,SKILLS]:
		table.make_read_only()

# Mirror foundations to give every faction the same trip to open water.
static func adapt(t:int, pos:Vector2i, shape:Vector2i = Vector2i.ONE) -> Vector2i:
	return Vector2i(pos.x if SIDES[t]>0 else -pos.x-shape.x, pos.y if VERTICAL[t]<0 else -pos.y-shape.y)

static func ground(c:Vector2i) -> bool:
	if c.y < -6 or c.y>5: return false
	var w:int=COAST[c.y+6]
	return c.x>=-w and c.x<w

static func area(k:String)->Vector2i:
	var definition=Catalog.get_building_def(k)
	if definition==null:definition=Catalog.get_landmark_def(k)
	if definition==null:return Vector2i.ONE
	return Vector2i(definition.footprint[0],definition.footprint[1])

static func shore(c:Vector2i) -> bool:
	for d in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
		if not ground(c+d): return true
	return false

static func clock(s:float) -> String:
	return "%02d:%02d" % [int(s/60),int(s)%60]

static func cost_text(cost:Array) -> String:
	var r:PackedStringArray=[]
	for n in cost.size():
		if cost[n]>0:r.append("%d%s"%[cost[n],RESOURCE[n]])
	return "   ".join(r)

static func race_unit_name(race:int,k:String)->String:
	if k=="worker" and race>=0 and race<WORKER_NAMES.size():return WORKER_NAMES[race]
	var unit=Catalog.unit_for(race,k)
	return unit.name if unit!=null else NAME.get(k,k)
