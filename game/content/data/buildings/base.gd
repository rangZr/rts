@tool
extends RefCounted

const ROWS := [
	{"id":"hall","name":"领主大厅","description":"居民在这里交付物资。守军会定期向巨兽齐射，受损后可修复。","hp":600,"footprint":[3,2],"age":1,"visual_id":"castle","cost":[],"deck_order":[-1,-1],"procedural":false},
	{"id":"house","name":"民居","description":"平民人口 +5，军事人口 +5。自动劳动力会在这里补充居民。","hp":180,"footprint":[2,1],"age":1,"visual_id":"house1","cost":[5,9,0,0],"deck_order":[0,-1],"procedural":false},
	{"id":"farm","name":"农田","description":"农民在这里采集粮食。士兵出征及维持驻军都会消耗粮食。","hp":120,"footprint":[2,2],"age":1,"visual_id":"farm","cost":[4,8,0,0],"deck_order":[1,-1],"procedural":true},
	{"id":"wood","name":"伐木场","description":"木材资源点。农民从附近树林采集木材并在这里存放。","hp":180,"footprint":[2,1],"age":1,"visual_id":"house3","cost":[6,6,0,0],"deck_order":[2,-1],"procedural":false},
	{"id":"mine","name":"矿场","description":"矿石资源点。农民从附近矿脉采集矿石并在这里存放。","hp":180,"footprint":[2,1],"age":1,"visual_id":"house2","cost":[7,10,0,0],"deck_order":[3,-1],"procedural":false},
	{"id":"mill","name":"磨坊","description":"食物资源点。附近农田每分钟额外产出粮食。","hp":180,"footprint":[2,1],"age":1,"visual_id":"house1","cost":[8,12,0,0],"deck_order":[4,-1],"procedural":false},
	{"id":"wall","name":"城墙","description":"由农民逐格修建，完工后阻拦来袭潮怪并吸收伤害。按住 Shift 可连续建造。","hp":295,"footprint":[1,1],"age":1,"visual_id":"wall","cost":[0,3,1,0],"deck_order":[-1,-1],"procedural":true},
	{"id":"camp","name":"兵营","description":"在练兵栏将居民训练为士兵。每座兵营可同时训练一人。","hp":260,"footprint":[2,2],"age":1,"visual_id":"barracks","cost":[12,16,2,0],"deck_order":[-1,0],"procedural":false},
	{"id":"market","name":"市场","description":"商人在市场与主城间运货，赚取金币。可用木材换取金币。","hp":180,"footprint":[2,1],"age":2,"visual_id":"archery","cost":[12,14,3,0],"deck_order":[5,-1],"procedural":false},
	{"id":"guard","name":"守卫塔","description":"攻击附近入侵者。守军反击也会扣除巨兽生命。","hp":275,"footprint":[1,1],"age":1,"visual_id":"tower","cost":[8,12,6,0],"deck_order":[-1,1],"procedural":false},
	{"id":"bolt","name":"雷塔","description":"自动脉冲并解锁 Q 落雷。离巨兽越近，雷光飞行时间越短。","hp":145,"footprint":[1,1],"age":2,"visual_id":"tower","cost":[15,18,10,0],"deck_order":[-1,3],"procedural":false},
	{"id":"school","name":"魔法学院","description":"解锁法师和修士，增加法力恢复和陨星伤害。","hp":180,"footprint":[2,2],"age":2,"visual_id":"monastery","cost":[14,14,8,0],"deck_order":[6,4],"procedural":false},
	{"id":"beacon","name":"瞭望塔","description":"揭示对方军力，扩大守卫塔射程。可向附近领地扩建。","hp":150,"footprint":[1,1],"age":2,"visual_id":"tower","cost":[7,9,4,0],"deck_order":[-1,5],"procedural":false},
	{"id":"outpost","name":"前哨营","description":"提供周围 7 格建造范围。附近士兵缓慢恢复生命值。","hp":180,"footprint":[2,1],"age":1,"visual_id":"house3","cost":[9,14,3,0],"deck_order":[-1,2],"procedural":false}
]
