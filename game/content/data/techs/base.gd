@tool
extends RefCounted

const ROWS := [
	{"id":"human_engineering","race":0,"levels":3,"research_time":[25,40,60],"base_cost":[15,6,7,0],"name":"工程","prerequisite":"","classic":false},
	{"id":"human_military_discipline","race":0,"levels":3,"research_time":[25,40,60],"base_cost":[12,8,6,0],"name":"军纪","prerequisite":"","classic":false},
	{"id":"human_royalty","race":0,"levels":3,"research_time":[25,40,60],"base_cost":[14,10,4,0],"name":"王室","prerequisite":"","classic":false},
	{"id":"legacy_arcana","race":-1,"levels":3,"research_time":[25,40,60],"base_cost":[15,6,7,0],"name":"奥术","prerequisite":"","classic":false},
	{"id":"final_verdict","race":-1,"levels":1,"research_time":[60],"base_cost":[90,30,70,0],"name":"终潮裁决","prerequisite":"school+age3","classic":false},
	{"id":"wealth","race":-1,"name":"商贸","levels":3,"research_time":[25,40,55],"base_cost":[14,10,4,0],"prerequisite":"","classic":true},
	{"id":"navy","race":-1,"name":"军备","levels":3,"research_time":[25,40,55],"base_cost":[12,8,6,0],"prerequisite":"","classic":true},
	{"id":"arcana","race":-1,"name":"奥术","levels":3,"research_time":[25,40,55],"base_cost":[15,6,7,0],"prerequisite":"","classic":true}
]
