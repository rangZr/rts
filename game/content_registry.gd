@tool
extends RefCounted
## Single-source content used by the V2 data checks and future consumers.
class_name ContentRegistry

const HUMAN_UNITS := [
	{"id":"human_spearman","race":0,"age":1,"name":"长枪兵","tier":1,"role":"frontline","cost":[5,0,0,4],"supply":1,"hp":110,"attack":14,"attack_interval":1.20,"attack_range":72,"speed":94,"attack_tags":["反骑兵"],"defense_tags":["轻型"],"counter_damage":{"骑兵":6},"train_time":4,"required_building":"camp","signature":"brace","visual_key":"lancer"},
	{"id":"human_shieldguard","race":0,"age":1,"name":"盾卫","tier":1,"role":"defender","cost":[6,2,1,4],"supply":1,"hp":135,"attack":10,"attack_interval":1.25,"attack_range":48,"speed":88,"attack_tags":["反轻型"],"defense_tags":["重型"],"counter_damage":{"轻型":4},"train_time":4,"required_building":"camp","signature":"shieldwall","visual_key":"warrior"},
	{"id":"human_gunner","race":0,"age":1,"name":"火枪手","tier":1,"role":"ranged","cost":[6,2,1,4],"supply":1,"hp":70,"attack":20,"attack_interval":1.90,"attack_range":180,"speed":96,"attack_tags":["反重型","反巨兽"],"defense_tags":["中型","远程"],"counter_damage":{"重型":8,"巨兽":10},"train_time":4,"required_building":"camp","signature":"volley","visual_key":"archer"},
	{"id":"human_knight","race":0,"age":2,"name":"骑士","tier":2,"role":"cavalry","cost":[9,2,1,4],"supply":2,"hp":160,"attack":22,"attack_interval":1.15,"attack_range":50,"speed":155,"attack_tags":["反远程"],"defense_tags":["骑兵"],"counter_damage":{"远程":7},"train_time":6,"required_building":"camp","signature":"charge","visual_key":"lancer"},
	{"id":"human_witch","race":0,"age":2,"name":"女巫","tier":2,"role":"caster","cost":[10,0,4,5],"supply":2,"hp":65,"attack":16,"attack_interval":1.50,"attack_range":170,"speed":100,"attack_tags":["反法术"],"defense_tags":["法术"],"counter_damage":{"法术":6},"train_time":6,"required_building":"school","extra_buildings":["school"],"signature":"weaken","visual_key":"monk"},
	{"id":"human_tank","race":0,"age":3,"name":"坦克","tier":2,"role":"siege","cost":[12,5,5,5],"supply":2,"hp":280,"attack":32,"attack_interval":2.20,"attack_range":150,"speed":60,"attack_tags":["反建筑"],"defense_tags":["重型"],"counter_damage":{"建筑":10},"train_time":6,"required_building":"camp","signature":"bastion","visual_key":"warrior"},
	{"id":"human_priest","race":0,"age":3,"name":"牧师","tier":2,"role":"support","cost":[8,0,2,5],"supply":2,"hp":75,"attack":9,"attack_interval":1.50,"attack_range":160,"speed":100,"attack_tags":["治疗"],"defense_tags":["法术"],"counter_damage":{},"train_time":6,"required_building":"school","extra_buildings":["school"],"signature":"heal","visual_key":"monk"},
	{"id":"human_colossus","race":0,"age":3,"name":"王庭巨像","tier":3,"role":"beast","cost":[20,8,10,6],"supply":5,"hp":900,"attack":45,"attack_interval":2.00,"attack_range":95,"speed":52,"attack_tags":["反建筑","反巨兽"],"defense_tags":["巨兽"],"counter_damage":{"建筑":12,"巨兽":12},"train_time":10,"required_building":"camp","signature":"aura","visual_key":"giant"}
]

# The three other races keep their legacy combat mechanics while exposing the
# complete eight-unit roster from the design. Every entry has its own
# immutable definition and global ID.
const LEGACY_UNITS := [
	{"id":"legacy_elf_sword","race":1,"age":1,"tier":1,"name":"游侠","role":"frontline","cost":[5,0,0,4],"supply":1,"hp":64,"attack":12,"attack_interval":1.15,"attack_range":46,"speed":140,"attack_tags":["反轻型"],"defense_tags":["轻型"],"counter_damage":{},"train_time":12,"required_building":"camp","signature":"growth","visual_key":"warrior"},
	{"id":"legacy_elf_bow","race":1,"age":1,"tier":1,"name":"猎手","role":"ranged","cost":[5,2,0,4],"supply":1,"hp":34,"attack":10,"attack_interval":1.18,"attack_range":182,"speed":126,"attack_tags":["反轻型"],"defense_tags":["远程","轻型"],"counter_damage":{},"train_time":13,"required_building":"camp","signature":"growth","visual_key":"archer"},
	{"id":"legacy_elf_spear","race":1,"age":1,"tier":1,"name":"角鹰兽","role":"frontline","cost":[6,0,2,4],"supply":1,"hp":94,"attack":13,"attack_interval":1.25,"attack_range":72,"speed":111,"attack_tags":["反骑兵"],"defense_tags":["中型"],"counter_damage":{"骑兵":5},"train_time":14,"required_building":"camp","signature":"growth","visual_key":"lancer"},
	{"id":"legacy_elf_monk","race":1,"age":2,"tier":2,"name":"影刺客","role":"support","cost":[8,0,2,5],"supply":1,"hp":51,"attack":6,"attack_interval":1.45,"attack_range":155,"speed":130,"attack_tags":["治疗"],"defense_tags":["法术"],"counter_damage":{},"train_time":20,"required_building":"school","signature":"growth","visual_key":"monk"},
	{"id":"legacy_elf_mage","race":1,"age":2,"tier":2,"name":"德鲁伊","role":"caster","cost":[9,0,4,5],"supply":2,"hp":39,"attack":22,"attack_interval":1.50,"attack_range":167,"speed":114,"attack_tags":["反重型","反巨兽"],"defense_tags":["法术"],"counter_damage":{"重型":6,"巨兽":8},"train_time":23,"required_building":"school","signature":"growth","visual_key":"monk"},
	{"id":"legacy_elf_raider","race":1,"age":2,"tier":2,"name":"星弦射手","role":"cavalry","cost":[7,0,1,4],"supply":1,"hp":55,"attack":16,"attack_interval":0.98,"attack_range":45,"speed":180,"attack_tags":["反远程"],"defense_tags":["骑兵","轻型"],"counter_damage":{},"train_time":18,"required_building":"camp","signature":"growth","visual_key":"warrior"},
	{"id":"legacy_elf_tree","race":1,"age":2,"tier":2,"name":"战争古树","role":"defender","cost":[14,4,5,0],"supply":3,"hp":360,"attack":28,"attack_interval":1.80,"attack_range":68,"speed":58,"attack_tags":["反建筑"],"defense_tags":["重型"],"counter_damage":{"建筑":10},"train_time":28,"required_building":"camp","signature":"guardian","visual_key":"giant"},
	{"id":"legacy_elf_deer","race":1,"age":3,"tier":3,"name":"天穹鹿王","role":"support","cost":[18,6,6,0],"supply":3,"hp":210,"attack":24,"attack_interval":1.35,"attack_range":120,"speed":178,"attack_tags":["支援"],"defense_tags":["骑兵"],"counter_damage":{},"train_time":30,"required_building":"school","signature":"starlight","visual_key":"monk"},
	{"id":"legacy_orc_sword","race":2,"age":1,"tier":1,"name":"兽人步兵","role":"frontline","cost":[5,0,0,4],"supply":1,"hp":104,"attack":16,"attack_interval":1.15,"attack_range":46,"speed":114,"attack_tags":["反轻型"],"defense_tags":["轻型"],"counter_damage":{},"train_time":12,"required_building":"camp","signature":"rage","visual_key":"warrior"},
	{"id":"legacy_orc_bow","race":2,"age":1,"tier":1,"name":"投斧猎手","role":"ranged","cost":[5,2,0,4],"supply":1,"hp":52,"attack":12,"attack_interval":1.18,"attack_range":182,"speed":108,"attack_tags":["反轻型"],"defense_tags":["远程","轻型"],"counter_damage":{},"train_time":13,"required_building":"camp","signature":"rage","visual_key":"archer"},
	{"id":"legacy_orc_spear","race":2,"age":1,"tier":1,"name":"投石车","role":"frontline","cost":[6,0,2,4],"supply":1,"hp":140,"attack":16,"attack_interval":1.25,"attack_range":72,"speed":94,"attack_tags":["反骑兵"],"defense_tags":["中型"],"counter_damage":{"骑兵":5},"train_time":14,"required_building":"camp","signature":"rage","visual_key":"lancer"},
	{"id":"legacy_orc_monk","race":2,"age":2,"tier":2,"name":"狂战士","role":"support","cost":[8,0,2,5],"supply":1,"hp":79,"attack":8,"attack_interval":1.45,"attack_range":155,"speed":110,"attack_tags":["治疗"],"defense_tags":["法术"],"counter_damage":{},"train_time":20,"required_building":"school","signature":"rage","visual_key":"monk"},
	{"id":"legacy_orc_mage","race":2,"age":2,"tier":2,"name":"狼骑兵","role":"caster","cost":[9,0,4,5],"supply":2,"hp":50,"attack":24,"attack_interval":1.50,"attack_range":167,"speed":98,"attack_tags":["反重型","反巨兽"],"defense_tags":["法术"],"counter_damage":{"重型":6,"巨兽":8},"train_time":23,"required_building":"school","signature":"rage","visual_key":"monk"},
	{"id":"legacy_orc_raider","race":2,"age":2,"tier":2,"name":"飞龙骑士","role":"cavalry","cost":[7,0,1,4],"supply":1,"hp":78,"attack":20,"attack_interval":0.98,"attack_range":45,"speed":157,"attack_tags":["反远程"],"defense_tags":["骑兵","轻型"],"counter_damage":{},"train_time":18,"required_building":"camp","signature":"rage","visual_key":"warrior"},
	{"id":"legacy_orc_shaman","race":2,"age":2,"tier":2,"name":"萨满","role":"support","cost":[10,0,4,5],"supply":2,"hp":68,"attack":15,"attack_interval":1.55,"attack_range":155,"speed":92,"attack_tags":["支援"],"defense_tags":["法术"],"counter_damage":{},"train_time":24,"required_building":"school","signature":"totem","visual_key":"monk"},
	{"id":"legacy_orc_rhino","race":2,"age":3,"tier":3,"name":"战争巨犀","role":"beast","cost":[20,8,7,0],"supply":4,"hp":520,"attack":42,"attack_interval":2.10,"attack_range":72,"speed":62,"attack_tags":["反建筑","冲撞"],"defense_tags":["巨兽"],"counter_damage":{"建筑":12},"train_time":32,"required_building":"camp","signature":"stampede","visual_key":"giant"},
	{"id":"legacy_undead_sword","race":3,"age":1,"tier":1,"name":"骸骨卫士","role":"frontline","cost":[9,0,0,0],"supply":1,"hp":72,"attack":13,"attack_interval":1.15,"attack_range":46,"speed":104,"attack_tags":["反轻型"],"defense_tags":["轻型"],"counter_damage":{},"train_time":12,"required_building":"camp","signature":"reclaim","visual_key":"warrior"},
	{"id":"legacy_undead_bow","race":3,"age":1,"tier":1,"name":"腐毒射手","role":"ranged","cost":[11,2,0,0],"supply":1,"hp":39,"attack":11,"attack_interval":1.18,"attack_range":182,"speed":101,"attack_tags":["反轻型"],"defense_tags":["远程","轻型"],"counter_damage":{},"train_time":13,"required_building":"camp","signature":"reclaim","visual_key":"archer"},
	{"id":"legacy_undead_spear","race":3,"age":1,"tier":1,"name":"石像鬼","role":"frontline","cost":[12,0,2,0],"supply":1,"hp":101,"attack":15,"attack_interval":1.25,"attack_range":72,"speed":85,"attack_tags":["反骑兵"],"defense_tags":["中型"],"counter_damage":{"骑兵":5},"train_time":14,"required_building":"camp","signature":"reclaim","visual_key":"lancer"},
	{"id":"legacy_undead_monk","race":3,"age":2,"tier":2,"name":"屠夫","role":"support","cost":[17,0,2,0],"supply":1,"hp":60,"attack":7,"attack_interval":1.45,"attack_range":155,"speed":85,"attack_tags":["治疗"],"defense_tags":["法术"],"counter_damage":{},"train_time":20,"required_building":"school","signature":"reclaim","visual_key":"monk"},
	{"id":"legacy_undead_mage","race":3,"age":2,"tier":2,"name":"死亡骑士","role":"caster","cost":[14,0,4,0],"supply":2,"hp":46,"attack":25,"attack_interval":1.50,"attack_range":167,"speed":88,"attack_tags":["反重型","反巨兽"],"defense_tags":["法术"],"counter_damage":{"重型":6,"巨兽":8},"train_time":23,"required_building":"school","signature":"reclaim","visual_key":"monk"},
	{"id":"legacy_undead_raider","race":3,"age":2,"tier":2,"name":"瘟疫弩车","role":"cavalry","cost":[15,0,1,0],"supply":1,"hp":58,"attack":17,"attack_interval":0.98,"attack_range":45,"speed":143,"attack_tags":["反远程"],"defense_tags":["骑兵","轻型"],"counter_damage":{},"train_time":18,"required_building":"camp","signature":"reclaim","visual_key":"warrior"},
	{"id":"legacy_undead_necromancer","race":3,"age":2,"tier":2,"name":"死灵巫师","role":"caster","cost":[18,0,6,0],"supply":2,"hp":58,"attack":19,"attack_interval":1.60,"attack_range":175,"speed":82,"attack_tags":["支援","反重型"],"defense_tags":["法术"],"counter_damage":{"重型":7},"train_time":26,"required_building":"school","signature":"raise_dead","visual_key":"monk"},
	{"id":"legacy_undead_dragon","race":3,"age":3,"tier":3,"name":"骨龙","role":"beast","cost":[22,0,9,0],"supply":4,"hp":480,"attack":46,"attack_interval":2.00,"attack_range":125,"speed":105,"attack_tags":["反建筑","范围"],"defense_tags":["巨兽","飞行"],"counter_damage":{"建筑":13},"train_time":34,"required_building":"camp","signature":"bone_storm","visual_key":"giant"}
]

const LANDMARKS := [
	{"id":"human_ironworks","race":0,"age":2,"name":"铁砧工坊","effect":"普通建筑建造费用降低 15%"},
	{"id":"human_knight_order","race":0,"age":2,"name":"骑士团驻地","effect":"骑士金币成本降低 2，冲锋冷却降低 2 秒"},
	{"id":"human_royal_court","race":0,"age":3,"name":"王庭地标","effect":"王庭巨像供给降低 1，王庭壁垒范围增加 80"},
	{"id":"human_cathedral","race":0,"age":3,"name":"教堂","effect":"牧师治疗量增加 6，圣盾冷却降低 4 秒"},
	{"id":"elf_moonwell","race":1,"age":2,"name":"月泉庭","effect":"附近单位缓慢恢复生命，魂法力回复提高"},
	{"id":"elf_lifetree","race":1,"age":2,"name":"生命古树","effect":"农田和树林采集效率提高 15%"},
	{"id":"elf_stargrove","race":1,"age":3,"name":"星界织坛","effect":"远程单位射程提高，法术冷却缩短"},
	{"id":"elf_thornspire","race":1,"age":3,"name":"荆棘高塔","effect":"范围内敌军受到持续荆棘伤害"},
	{"id":"orc_warbanner","race":2,"age":2,"name":"战旗大厅","effect":"附近军队获得攻击和移速加成"},
	{"id":"orc_ancestral_fire","race":2,"age":2,"name":"祖火台","effect":"军队训练费用降低，近战单位生命提高"},
	{"id":"orc_bloodforge","race":2,"age":3,"name":"裂阵熔炉","effect":"重型单位攻击提高，建筑伤害提高"},
	{"id":"orc_warchief_hall","race":2,"age":3,"name":"酋长战厅","effect":"领主技能冷却缩短，军队供给上限提高"},
	{"id":"undead_soulforge","race":3,"age":2,"name":"魂铸炉","effect":"击杀敌军额外积累魂质，亡灵单位训练加速"},
	{"id":"undead_crypt","race":3,"age":2,"name":"骨冢","effect":"附近亡灵单位获得护甲，尸骸回收效率提高"},
	{"id":"undead_necropolis","race":3,"age":3,"name":"亡灵墓城","effect":"魂质上限提高，召唤物持续时间延长"},
	{"id":"undead_soulwell","race":3,"age":3,"name":"魂井","effect":"魂质持续回复，魂雾术冷却缩短"}
]
const TECHS := [
	{"id":"human_engineering","race":0,"levels":3,"research_time":[25,40,60],"base_cost":[15,6,7,0],"name":"工程"},
	{"id":"human_military_discipline","race":0,"levels":3,"research_time":[25,40,60],"base_cost":[12,8,6,0],"name":"军纪"},
	{"id":"human_royalty","race":0,"levels":3,"research_time":[25,40,60],"base_cost":[14,10,4,0],"name":"王室"},
	{"id":"legacy_arcana","race":-1,"levels":3,"research_time":[25,40,60],"base_cost":[15,6,7,0],"name":"奥术"},
	{"id":"final_verdict","race":-1,"levels":1,"research_time":[60],"base_cost":[90,30,70,0],"name":"终潮裁决","prerequisite":"school+age3"}
]
const ITEMS := [
	{"id":"iron_seal","name":"铁印","effect":"建筑耐久 +10%"},
	{"id":"royal_banner","name":"王室旗帜","effect":"领主光环范围 +30"},
	{"id":"tide_lens","name":"潮汐透镜","effect":"法术伤害 +8%"}
]
const RACES := [
	{"id":"human","race":0,"name":"人类","roster":["human_spearman","human_shieldguard","human_gunner","human_knight","human_witch","human_tank","human_priest","human_colossus"],"hero":"human_lord","techs":["human_engineering","human_military_discipline","human_royalty"],"landmarks":["human_ironworks","human_knight_order","human_royal_court","human_cathedral"]},
	{"id":"elf_legacy","race":1,"name":"精灵","roster":["legacy_elf_sword","legacy_elf_bow","legacy_elf_spear","legacy_elf_monk","legacy_elf_mage","legacy_elf_raider","legacy_elf_tree","legacy_elf_deer"],"hero":"legacy_elf_lord","techs":["legacy_arcana"],"landmarks":["elf_moonwell","elf_lifetree","elf_stargrove","elf_thornspire"]},
	{"id":"orc_legacy","race":2,"name":"兽族","roster":["legacy_orc_sword","legacy_orc_bow","legacy_orc_spear","legacy_orc_monk","legacy_orc_mage","legacy_orc_raider","legacy_orc_shaman","legacy_orc_rhino"],"hero":"legacy_orc_lord","techs":["legacy_arcana"],"landmarks":["orc_warbanner","orc_ancestral_fire","orc_bloodforge","orc_warchief_hall"]},
	{"id":"undead_legacy","race":3,"name":"亡灵","roster":["legacy_undead_sword","legacy_undead_bow","legacy_undead_spear","legacy_undead_monk","legacy_undead_mage","legacy_undead_raider","legacy_undead_necromancer","legacy_undead_dragon"],"hero":"legacy_undead_lord","techs":["legacy_arcana"],"landmarks":["undead_soulforge","undead_crypt","undead_necropolis","undead_soulwell"]}
]
const HEROES := [
	{"id":"human_lord","race":0,"name":"晨盾公爵阿尔德里克","passive":"formation_aura","abilities":["human_inspire","human_sanctuary","human_royal_command"]},
	{"id":"legacy_elf_lord","race":1,"name":"星歌女王伊芙琳","passive":"legacy_growth","abilities":["elf_song","elf_bloom","elf_starlight"]},
	{"id":"legacy_orc_lord","race":2,"name":"裂颅酋长格罗姆","passive":"legacy_charge","abilities":["orc_roar","orc_bloodlust","orc_stampede"]},
	{"id":"legacy_undead_lord","race":3,"name":"骨冠君主伊萨尔","passive":"legacy_reclaim","abilities":["undead_raise","undead_mist","undead_apocalypse"]}
]
const ABILITIES := [
	{"id":"human_inspire","cost":20,"cooldown":18},
	{"id":"human_sanctuary","cost":30,"cooldown":24},
	{"id":"human_royal_command","cost":50,"cooldown":45},
	{"id":"elf_song","cost":20,"cooldown":18},
	{"id":"elf_bloom","cost":30,"cooldown":24},
	{"id":"elf_starlight","cost":50,"cooldown":45},
	{"id":"orc_roar","cost":20,"cooldown":18},
	{"id":"orc_bloodlust","cost":30,"cooldown":24},
	{"id":"orc_stampede","cost":50,"cooldown":45},
	{"id":"undead_raise","cost":20,"cooldown":18},
	{"id":"undead_mist","cost":30,"cooldown":24},
	{"id":"undead_apocalypse","cost":50,"cooldown":45},
	{"id":"verdict","cost":80,"cooldown":120}
]

const ALL_UNITS := HUMAN_UNITS + LEGACY_UNITS

static func get_unit_def(id:String):
	for unit in ALL_UNITS:
		if unit.id==id:return unit
	return null

static func unit_description(id:String)->String:
	var unit=get_unit_def(id)
	if unit==null:return ""
	var descriptions={
		"frontline":"近战前排单位，适合守家、占点并保护远程部队。",
		"defender":"重装防御单位，能够在交战中心承受更多伤害。",
		"ranged":"远程火力单位，可在敌人接近前持续输出。",
		"cavalry":"高速机动单位，适合突袭远程目标和抢占据点。",
		"caster":"远程法术单位，擅长针对重型目标和潮怪。",
		"siege":"攻城单位，对建筑和大型目标造成高额伤害。",
		"support":"支援单位，能治疗或强化附近友军。",
		"beast":"巨兽级单位，拥有高生命和范围压制能力。"
	}
	return str(descriptions.get(str(unit.get("role","")),"战斗单位，拥有独立的攻击和防御属性。"))

static func get_landmark_def(id:String):
	for landmark in LANDMARKS:
		if landmark.id==id:return landmark
	return null

static func get_tech_def(id:String):
	for tech in TECHS:
		if tech.id==id:return tech
	return null

static func get_item_def(id:String):
	for item in ITEMS:
		if item.id==id:return item
	return null

static func get_race_def(id:String):
	for race in RACES:
		if race.id==id:return race
	return null

static func get_hero_def(id:String):
	for hero in HEROES:
		if hero.id==id:return hero
	return null

static func get_ability_def(id:String):
	for ability in ABILITIES:
		if ability.id==id:return ability
	return null

static func validate_all()->Array[String]:
	var errors:Array[String]=[]
	var ids={}
	if HUMAN_UNITS.size()!=8:errors.append("human roster must contain 8 units")
	if LEGACY_UNITS.size()!=24:errors.append("legacy rosters must contain 24 units")
	for unit in ALL_UNITS:
		var id:String=unit.get("id","")
		if id.is_empty() or ids.has(id): errors.append("duplicate or empty unit id: "+id)
		ids[id]=true
		for key in ["race","age","name","tier","role","cost","supply","hp","attack","attack_interval","attack_range","speed","attack_tags","defense_tags","counter_damage","train_time","required_building","signature","visual_key"]:
			if not unit.has(key): errors.append(id+" missing "+key)
		if "法术单位" in unit.get("defense_tags",[]):errors.append(id+" uses retired spell defense tag")
	for race in RACES:
		for unit_id in race.roster:
			if get_unit_def(unit_id)==null:errors.append("missing roster unit: "+str(unit_id))
			
		var race_landmarks:Array=race.get("landmarks",[])
		if race_landmarks.size()!=4:errors.append(str(race.id)+" must expose four landmarks")
		for landmark_id in race_landmarks:
			var landmark=get_landmark_def(str(landmark_id))
			if landmark==null:errors.append("missing race landmark: "+str(landmark_id))
			elif int(landmark.race)!=int(race.race):errors.append("landmark race mismatch: "+str(landmark_id))
	for group in [LANDMARKS,TECHS,ITEMS,RACES,HEROES,ABILITIES]:
		var group_ids={}
		for definition in group:
			var definition_id:String=definition.get("id","")
			if definition_id.is_empty() or group_ids.has(definition_id):errors.append("duplicate content id: "+definition_id)
			group_ids[definition_id]=true
	return errors



