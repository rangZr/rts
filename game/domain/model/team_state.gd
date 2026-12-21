@tool
class_name TeamState
extends RefCounted
const SiteStateType=preload("site_state.gd")
const ResearchJobType=preload("research_job.gd")
const CastStateType=preload("cast_state.gd")
const UnitStateType=preload("unit_state.gd")

var id: int
var race: int
var soul: int
var level: int
var score: int
var villagers: int
var army: int
var party: int
var wave: int
var best: int
var kills: int
var jobs_done: int
var surge: int
var next_id: int
var repairs: int
var gems: int
var hero_xp: int
var hero_level: int
var upkeep_remainder: int
var campaign: int
var age: int
var mana: float
var income: float
var arrows: float
var minion_time: float
var heal: float
var bonus: float
var ai_timer: float
var worker_timer: float
var hero_boost: float
var hero_shield: float
var worker_ring: float
var worker_ring_angle: float
var worker_ring_flash: float
var flagged: bool
var trade_license: bool
var worker_auto: bool
var worker_pause: String
var labor_focus: String
var base: Vector2
var flag: Vector2
var res: Array
var people: Array
var buildings: Array
var objects: Array
var wanderers: Array
var threats: Array
var sources: Array
var trains: Array
var research_queue: Array
var train_queue: Array
var tree_queue: Array
var underground_queue: Array
var corpses: Array
var mist_fields: Array
var caravans: Array
var market_stock: Array
var items: Array
var tech: Dictionary
var occupied: Dictionary
var count: Dictionary
var cool: Dictionary
var hero_cool: Dictionary
var landmarks: Dictionary
var landmark_choice: Dictionary
var route: AStarGrid2D
var recruit: SiteStateType
var garrison: RefCounted
var lord: UnitStateType
var research: ResearchJobType
var cast: CastStateType
var landmark_build: Variant

func landmark_status(key: String) -> String:
	return landmarks[key].state if landmarks.has(key) else ""

func landmark_snapshot() -> Dictionary:
	var result={}
	for key in landmarks:result[key]=landmarks[key].wire()
	return result

func research_snapshot():
	return research.wire() if research!=null else null

func queue_snapshot() -> Array:
	return research_queue.map(func(job):return job.wire())
