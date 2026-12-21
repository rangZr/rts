@tool
extends RefCounted

const ROWS := [
	{"id":"human_ironworks","race":0,"age":2,"name":"铁砧工坊","effect":"普通建筑建造费用降低 15%","hp":220,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"human_ironworks","fallback_visual_id":"house1"},
	{"id":"human_knight_order","race":0,"age":2,"name":"骑士团驻地","effect":"骑士金币成本降低 2，冲锋冷却降低 2 秒","hp":220,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"human_knight_order","fallback_visual_id":"house1"},
	{"id":"human_royal_court","race":0,"age":3,"name":"王庭地标","effect":"王庭巨像供给降低 1，王庭壁垒范围增加 80","hp":240,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"human_royal_court","fallback_visual_id":"house1"},
	{"id":"human_cathedral","race":0,"age":3,"name":"教堂","effect":"牧师治疗量增加 6，圣盾冷却降低 4 秒","hp":240,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"human_cathedral","fallback_visual_id":"house1"},
	{"id":"elf_moonwell","race":1,"age":2,"name":"月泉庭","effect":"附近单位缓慢恢复生命，魂法力回复提高","hp":180,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"elf_moonwell","fallback_visual_id":"house1"},
	{"id":"elf_lifetree","race":1,"age":2,"name":"生命古树","effect":"农田和树林采集效率提高 15%","hp":180,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"elf_lifetree","fallback_visual_id":"house1"},
	{"id":"elf_stargrove","race":1,"age":3,"name":"星界织坛","effect":"远程单位射程提高，法术冷却缩短","hp":180,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"elf_stargrove","fallback_visual_id":"house1"},
	{"id":"elf_thornspire","race":1,"age":3,"name":"荆棘高塔","effect":"范围内敌军受到持续荆棘伤害","hp":180,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"elf_thornspire","fallback_visual_id":"house1"},
	{"id":"orc_warbanner","race":2,"age":2,"name":"战旗大厅","effect":"附近军队获得攻击和移速加成","hp":180,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"orc_warbanner","fallback_visual_id":"house1"},
	{"id":"orc_ancestral_fire","race":2,"age":2,"name":"祖火台","effect":"军队训练费用降低，近战单位生命提高","hp":180,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"orc_ancestral_fire","fallback_visual_id":"house1"},
	{"id":"orc_bloodforge","race":2,"age":3,"name":"裂阵熔炉","effect":"重型单位攻击提高，建筑伤害提高","hp":180,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"orc_bloodforge","fallback_visual_id":"house1"},
	{"id":"orc_warchief_hall","race":2,"age":3,"name":"酋长战厅","effect":"领主技能冷却缩短，军队供给上限提高","hp":180,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"orc_warchief_hall","fallback_visual_id":"house1"},
	{"id":"undead_soulforge","race":3,"age":2,"name":"魂铸炉","effect":"击杀敌军额外积累魂质，亡灵单位训练加速","hp":180,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"undead_soulforge","fallback_visual_id":"house1"},
	{"id":"undead_crypt","race":3,"age":2,"name":"骨冢","effect":"附近亡灵单位获得护甲，尸骸回收效率提高","hp":180,"footprint":[2,1],"cost":[18,20,10,0],"visual_id":"undead_crypt","fallback_visual_id":"house1"},
	{"id":"undead_necropolis","race":3,"age":3,"name":"亡灵墓城","effect":"魂质上限提高，召唤物持续时间延长","hp":180,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"undead_necropolis","fallback_visual_id":"house1"},
	{"id":"undead_soulwell","race":3,"age":3,"name":"魂井","effect":"魂质持续回复，魂雾术冷却缩短","hp":180,"footprint":[2,1],"cost":[36,40,20,0],"visual_id":"undead_soulwell","fallback_visual_id":"house1"}
]
