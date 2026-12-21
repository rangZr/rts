@tool
extends RefCounted
## Shared design data. Costs are always [coin, timber, ore, food].
const STEP := 0.05
const CELL := 64
const HOME := [Vector2(-864,512),Vector2(864,512),Vector2(864,-512),Vector2(-864,-512)]
const LORDS := ["蓝湾","赤帆","金穗","紫礁"]
const RACE_NAMES := ["人类","精灵","兽族","亡灵"]
const RACE_LORDS := ["晨盾公爵阿尔德里克","星歌女王伊芙琳","裂颅酋长格罗姆","骨冠君主伊萨尔"]
const RACE_SHORT := ["阵型 · 工程 · 续航","经典 · 兼容 · 迁移中","经典 · 兼容 · 迁移中","经典 · 兼容 · 迁移中"]
const RACE_TINT := [Color("d9a95d"),Color("86d89b"),Color("d66a4f"),Color("b487d7")]
const RACE_PASSIVE := ["编队条例：领主附近部队获得协同加成","自然共鸣：森林与生命树提高生长和视野","血战本能：近战单位获得生命与冲锋伤害","死幕回收：击杀敌军时积累魂质并提高召唤效率"]
const RACE_UNITS := [
	["长枪兵","盾卫","火枪手","骑士","女巫","坦克","牧师","王庭巨像"],
	["游侠","猎手","角鹰兽","影刺客","德鲁伊","星弦射手","战争古树","天穹鹿王"],
	["兽人步兵","投斧猎手","投石车","狂战士","狼骑兵","飞龙骑士","萨满","战争巨犀"],
	["骸骨卫士","腐毒射手","石像鬼","屠夫","死亡骑士","瘟疫弩车","死灵巫师","骨龙"]
]
const RACE_BUILDINGS := [
	["农田","铁砧工坊","市场","兵营","火药工坊","教堂","王庭地标","炮垒"],
	["月泉庭","生命树","星界织坛","根脉庭","树冠工坊","月影祭坛","古树地标","荆棘塔"],
	["兽栏","裂阵图腾","祖火台","兽兵营","猎杀号角","萨满祭坛","战旗地标","投石台"],
	["尸骸工坊","灵魂尖塔","死灵祭坛","骨营","瘟疫工坊","诅咒圣所","墓穴地标","魂火塔"]
]
const UNIT_ATTACK_TAGS := {
	"sword":["反轻型"],"bow":["反轻型"],"spear":["反骑兵"],"monk":["治疗"],"mage":["反重型","反巨兽"],"raider":["反远程"],
}
const UNIT_DEFENSE_TAGS := {
	"sword":["轻型"],"bow":["远程","轻型"],"spear":["中型"],"monk":["法术"],"mage":["法术"],"raider":["骑兵","轻型"],
}
const RACE_HP_SCALE := [[1.15,1.08,1.0,1.0,0.95,1.16],[0.80,0.76,0.82,0.82,0.78,0.88],[1.30,1.16,1.22,1.25,1.0,1.34],[0.90,0.86,0.88,0.94,0.92,0.98]]
const RACE_DAMAGE_SCALE := [[1.05,1.05,1.06,1.08,1.02,1.04],[0.92,0.95,0.90,1.02,0.96,1.0],[1.22,1.10,1.16,1.28,1.05,1.25],[1.02,1.00,1.05,1.08,1.10,1.04]]
const RACE_SPEED_SCALE := [[0.92,0.94,0.90,1.05,0.92,0.96],[1.25,1.15,1.18,1.28,1.10,1.20],[1.02,0.98,1.0,1.12,0.94,1.05],[0.94,0.92,0.90,1.0,0.98,0.95]]
const TINT := [Color("79ccff"),Color("ff7c69"),Color("ffd662"),Color("df9cff")]
const FLAG := [Color("3480dd"),Color("d54c42"),Color("ebaa2f"),Color("9055d2")]
const RESOURCE := ["金币","木材","矿石","粮食"]
const MAPS:=["翠绿王境"]
const STANCES:=["主动进攻","区域防守","坚守位置"]
const OBJECTIVES:=["gold","merc","watch","relic","fort"]
const BENEFIT:={"gold":"每 6 秒获得 5 金币与 3 矿石","merc":"每 42 秒增援一名士兵","watch":"提供 18 格范围的视野","relic":"法力回复每秒额外增加 1 点","fort":"自动射击附近的敌军"}
const GRASS_TIP:={"market":"商人往返市场和主城赚取金币。可用木材换取金币。","sword":"攻防均衡的前排步兵，适合守家、占点或掩护弓手。","monk":"需要学院。攻击时能治疗附近一名友军。","raider":"移动迅速，适合抢占据点和突袭敌方建筑。","navy":"每级提升军队伤害 20%，上限三级。"}
const MODES := ["领主速战","长战","终焉练习"]
const PHASE := ["苏醒","侵袭","狂暴","终焉"]
const LABELS := ["经济建筑","军事建筑","军队","科技","地标"]
# The bottom command tray is deliberately data driven.  The first two rows
# use the real build keys, so the existing simulation and placement rules stay
# authoritative.  The eight troop slots expose race-facing names while the
# last two reuse the closest production archetype in this demo.  That keeps
# every visible slot actionable and keeps repeated clicks in the same train
# queue.
const DECK := [
	["house","farm","wood","mine","mill","market","school"],
	["camp","guard","outpost","bolt","school","beacon"],
	["sword","bow","spear","monk","mage","raider"],
	["wealth","navy","arcana","crown","trade","repair","arcana","navy","wealth","crown","trade","repair"]
]
const DECK_LABELS := [
	["民居","农田","伐木场","矿场","磨坊","铁匠铺","学院"],
	["兵营 · 剑士","箭术营 · 弓手","骑兵营 · 枪兵","前哨营","魔法学院 · 法师","攻城工坊 · 雷塔"],
	["长枪兵","盾卫","火枪手","骑士","女巫","突袭兵","王庭巨像","远古守卫"],
	["商贸学","军备学","奥术学","王冠升级","贸易协定","快速修缮","据点工程","前线后勤","丰收法典","领主统御","市场网络","修复学"]
]
const COMMAND := ["rally","thunder","meteor","verdict","soulmist"]
const SHORT := ["E","V","Z","X","Q","R"]
const SKILLS := ["wealth","navy","arcana"]
const TROOPS := ["sword","bow","spear","monk","mage","raider"]
const HUMAN_V2_KEYS := ["human_spearman","human_shieldguard","human_gunner","human_knight","human_witch","human_tank","human_priest","human_colossus"]
const HUMAN_V2_ALIAS := {
	"human_spearman":"spear","human_shieldguard":"sword","human_gunner":"bow",
	"human_knight":"raider","human_witch":"mage","human_tank":"raider",
	"human_priest":"monk","human_colossus":"spear"
}
const HUMAN_LANDMARK_KEYS := ["human_ironworks","human_knight_order","human_royal_court","human_cathedral"]
const ELF_LANDMARK_KEYS := ["elf_moonwell","elf_lifetree","elf_stargrove","elf_thornspire"]
const ORC_LANDMARK_KEYS := ["orc_warbanner","orc_ancestral_fire","orc_bloodforge","orc_warchief_hall"]
const UNDEAD_LANDMARK_KEYS := ["undead_soulforge","undead_crypt","undead_necropolis","undead_soulwell"]
const RACE_LANDMARK_KEYS := [HUMAN_LANDMARK_KEYS,ELF_LANDMARK_KEYS,ORC_LANDMARK_KEYS,UNDEAD_LANDMARK_KEYS]
const ALL_LANDMARK_KEYS := HUMAN_LANDMARK_KEYS+ELF_LANDMARK_KEYS+ORC_LANDMARK_KEYS+UNDEAD_LANDMARK_KEYS
const WORK := ["wood","mine","farm","market"]
const NAME := {
	"gold":"黄金矿场","merc":"雇佣兵营地","watch":"远古瞭望塔","relic":"魔法遗迹","fort":"前线堡垒",
	"outpost":"前哨营","assault":"进攻巨兽","guardpost":"驻守据点","muster":"集结新兵",
	"hall":"领主大厅","house":"民居","farm":"农田","wood":"伐木场","mine":"矿场","mill":"磨坊",
	"market":"市场","wall":"城墙","camp":"兵营","guard":"守卫塔",
	"bolt":"雷塔","school":"魔法学院","beacon":"瞭望塔","sword":"剑士","bow":"弓手",
	"spear":"枪兵","monk":"修士","mage":"法师","raider":"突袭兵","wealth":"商贸",
	"navy":"军备","arcana":"奥术","recruit":"招募","rally":"集结",
	"verdict":"终潮裁决","thunder":"落雷","meteor":"陨星","crown":"升级大厅","trade":"交易","repair":"修缮",
	"human_ironworks":"铁砧工坊","human_knight_order":"骑士团驻地","human_royal_court":"王庭地标","human_cathedral":"教堂",
	"elf_moonwell":"月泉庭","elf_lifetree":"生命古树","elf_stargrove":"星界织坛","elf_thornspire":"荆棘高塔",
	"orc_warbanner":"战旗大厅","orc_ancestral_fire":"祖火台","orc_bloodforge":"裂阵熔炉","orc_warchief_hall":"酋长战厅",
	"undead_soulforge":"魂铸炉","undead_crypt":"骨冢","undead_necropolis":"亡灵墓城","undead_soulwell":"魂井",
	"lord":"领主","worker":"居民","wanderer":"流民","guardian":"守护者","kraken":"潮渊巨兽","tentacle":"巨兽触手",
	"slime":"潮怪","eye":"深海之眼","invasion":"突袭队","arrow":"守军齐射",
	"echo":"反击","auto":"雷塔脉冲","soulmist":"魂雾术","storm":"风暴","chest":"漂流宝箱"
}
const TIP := {
	"outpost":"提供周围 7 格建造范围。附近士兵缓慢恢复生命值。",
	"hall":"居民在这里交付物资。守军会定期向巨兽齐射，受损后可修复。",
	"house":"平民人口 +5，军事人口 +5。自动劳动力会在这里补充居民。",
	"farm":"农民在这里采集粮食。士兵出征及维持驻军都会消耗粮食。",
	"wood":"木材资源点。农民从附近树林采集木材并在这里存放。",
	"mine":"矿石资源点。农民从附近矿脉采集矿石并在这里存放。",
	"mill":"食物资源点。附近农田每分钟额外产出粮食。",
	"market":"商人在市场与主城间运货，赚取金币。可用木材换取金币。",
	"wall":"由农民逐格修建，完工后阻拦来袭潮怪并吸收伤害。按住 Shift 可连续建造。",
	"camp":"在练兵栏将居民训练为士兵。每座兵营可同时训练一人。",
	"guard":"攻击附近入侵者。守军反击也会扣除巨兽生命。",
	"bolt":"自动脉冲并解锁 Q 落雷。离巨兽越近，雷光飞行时间越短。",
	"school":"解锁法师和修士，增加法力恢复和陨星伤害。",
	"beacon":"揭示对方军力，扩大守卫塔射程。可向附近领地扩建。",
	"sword":"近战护卫。耐久与伤害均衡，适合守家或占点。",
	"bow":"远程射击，能在潮怪靠岸时提前迎击。",
	"spear":"高耐久前排，抵御突袭并优先接近潮怪。",
	"monk":"需要学院。攻击时能治疗附近守军。",
	"mage":"需要学院。高伤害远程攻击。",
	"raider":"移动迅速，适合抢占据点和突袭敌方建筑。","guardian":"中立兴趣点守护者，清除后才能开始占领。",
	"wealth":"每级提高 30% 交付收益。上限三级。",
	"navy":"经典军备研究，每级提升 20% 军队伤害。上限三级。",
	"arcana":"每级提高法术伤害及法力恢复。上限三级。",
	"recruit":"旧版流民命令已停用。居民由自动劳动力政策补充。",
	"rally":"在陆地插旗，召集守军。领主附近的士兵伤害额外提升 25%。",
	"verdict":"终局研究。长时间蓄力后对巨兽造成 8% 最大生命伤害，生命低于 12% 时直接处决。",
	"thunder":"由最近的可用雷塔发射。0.9 秒蓄力，再按距离飞行。无需法力。",
	"meteor":"消耗 60 法力。蓄力 2.2 秒，飞行 1.1 秒，直接轰击巨兽。",
	"crown":"提升大厅等级。每级增加 3 人口、解锁更远的建地并强化齐射。",
	"trade":"需要市场。以 12 木材换取 10 金币。",
	"repair":"修复伤势最重的建筑。工人平时也会自动维修。",
	"soulmist":"亡灵完成魂雾术后消耗 30 魂质制造持续 16 秒的召唤迷雾，最多同时存在两个区域。"
}
const COST := {
	"outpost":[9,14,3,0],"house":[5,9,0,0],"farm":[4,8,0,0],"wood":[6,6,0,0],"mine":[7,10,0,0],
	"mill":[8,12,0,0],"market":[12,14,3,0],"camp":[12,16,2,0],"guard":[8,12,6,0],
	"bolt":[15,18,10,0],"school":[14,14,8,0],"beacon":[7,9,4,0],"wall":[0,3,1,0],
	"sword":[5,0,0,4],"bow":[5,2,0,4],"spear":[6,0,2,4],"monk":[8,0,2,5],
	"mage":[9,0,4,5],"raider":[7,0,1,4],"recruit":[6,0,0,0],
	"trade":[0,12,0,0],"repair":[2,3,0,0],"soulmist":[0,0,0,0],
	"wealth":[14,10,4,0],"navy":[12,8,6,0],"arcana":[15,6,7,0],"crown":[18,20,10,0]
}
const BUILD_LEVEL := {"hall":1,"house":1,"farm":1,"wood":1,"mine":1,"mill":1,"wall":1,"camp":1,"market":2,"guard":1,"bolt":2,"school":2,"beacon":2}
const TROOP_LEVEL := {"sword":1,"bow":1,"spear":1,"monk":2,"mage":2,"raider":2}
# Occupied foundation, independent of the illustration overhang.
const SIZE := {
	"outpost":Vector2i(2,1),"hall":Vector2i(3,2),"house":Vector2i(2,1),"camp":Vector2i(2,2),
	"farm":Vector2i(2,2),"wood":Vector2i(2,1),"market":Vector2i(2,1),
	"school":Vector2i(2,2),"mine":Vector2i(2,1),"mill":Vector2i(2,1),
	# V2 landmarks use a normal two-cell foundation until dedicated art exists.
	"human_ironworks":Vector2i(2,1),"human_knight_order":Vector2i(2,1),
	"human_royal_court":Vector2i(2,1),"human_cathedral":Vector2i(2,1),
	"elf_moonwell":Vector2i(2,1),"elf_lifetree":Vector2i(2,1),"elf_stargrove":Vector2i(2,1),"elf_thornspire":Vector2i(2,1),
	"orc_warbanner":Vector2i(2,1),"orc_ancestral_fire":Vector2i(2,1),"orc_bloodforge":Vector2i(2,1),"orc_warchief_hall":Vector2i(2,1),
	"undead_soulforge":Vector2i(2,1),"undead_crypt":Vector2i(2,1),"undead_necropolis":Vector2i(2,1),"undead_soulwell":Vector2i(2,1)
}
const HP := {"hall":600,"wall":295,"guard":275,"bolt":145,"beacon":150,"camp":260,"farm":120,
	"human_ironworks":220,"human_knight_order":220,"human_royal_court":240,"human_cathedral":240}
const MODEL := {
	"outpost":"house3","hall":"castle","house":"house1","wood":"house3","mine":"house2","market":"archery",
	"camp":"barracks","guard":"tower","school":"monastery","beacon":"tower","bolt":"tower","mill":"house1",
	"human_ironworks":"house1","human_knight_order":"house1","human_royal_court":"house1","human_cathedral":"house1",
	"elf_moonwell":"house1","elf_lifetree":"house1","elf_stargrove":"house1","elf_thornspire":"house1",
	"orc_warbanner":"house1","orc_ancestral_fire":"house1","orc_bloodforge":"house1","orc_warchief_hall":"house1",
	"undead_soulforge":"house1","undead_crypt":"house1","undead_necropolis":"house1","undead_soulwell":"house1"
}
const PERSON := {"sword":"warrior","bow":"archer","spear":"lancer","monk":"monk","mage":"monk","raider":"warrior"}
const SOLDIER := { # Health, power, radius, seconds, speed
	"sword":[80,13,46,1.15,112],"bow":[45,11,182,1.18,110],
	"spear":[115,14,72,1.25,94],"monk":[65,7,155,1.45,110],
	"mage":[50,23,167,1.50,104],"raider":[62,16,45,0.98,150]
}
const COAST := [6,8,9,10,10,10,10,10,9,9,8,6]
const SIDES := [1,-1,-1,1]
const VERTICAL := [-1,-1,1,1]
const VEC := [Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1),Vector2(1,1)]
# Mirror foundations to give every faction the same trip to open water.
static func adapt(t:int, pos:Vector2i, shape:Vector2i = Vector2i.ONE) -> Vector2i:
	return Vector2i(pos.x if SIDES[t]>0 else -pos.x-shape.x, pos.y if VERTICAL[t]<0 else -pos.y-shape.y)

static func cell(t:int, p:Vector2) -> Vector2i:
	return Vector2i(((p-HOME[t])/CELL).floor())

static func spot(t:int, tile:Vector2i, sz:=Vector2i.ONE) -> Vector2:
	return HOME[t]+Vector2(tile*CELL)+Vector2(sz)*32

static func ground(c:Vector2i) -> bool:
	if c.y < -6 or c.y>5: return false
	var w:int=COAST[c.y+6]
	return c.x>=-w and c.x<w

static func area(k:String)->Vector2i:
	return SIZE.get(k,Vector2i.ONE)

static func base_hp(k:String)->int:
	return HP.get(k,180)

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
	var index=TROOPS.find(k)
	if index>=0 and race>=0 and race<RACE_UNITS.size():
		return RACE_UNITS[race][index]
	return NAME.get(k,k)


