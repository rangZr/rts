@tool
extends RefCounted

const ROWS := [
	{"id":"human_inspire","cost":20,"cooldown":18,"name":"鼓舞","cast_time":0.0,"duration":8.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"human_sanctuary","cost":30,"cooldown":24,"name":"圣盾","cast_time":0.0,"duration":5.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"human_royal_command","cost":50,"cooldown":45,"name":"王者命令","cast_time":0.0,"duration":15.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"elf_song","cost":20,"cooldown":18,"name":"鼓舞","cast_time":0.0,"duration":8.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"elf_bloom","cost":30,"cooldown":24,"name":"圣盾","cast_time":0.0,"duration":5.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"elf_starlight","cost":50,"cooldown":45,"name":"王者命令","cast_time":0.0,"duration":15.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"orc_roar","cost":20,"cooldown":18,"name":"鼓舞","cast_time":0.0,"duration":8.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"orc_bloodlust","cost":30,"cooldown":24,"name":"圣盾","cast_time":0.0,"duration":5.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"orc_stampede","cost":50,"cooldown":45,"name":"王者命令","cast_time":0.0,"duration":15.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"undead_raise","cost":20,"cooldown":18,"name":"鼓舞","cast_time":0.0,"duration":8.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"undead_mist","cost":30,"cooldown":24,"name":"圣盾","cast_time":0.0,"duration":5.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"undead_apocalypse","cost":50,"cooldown":45,"name":"王者命令","cast_time":0.0,"duration":15.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0},
	{"id":"verdict","cost":80,"cooldown":120,"name":"终潮裁决","cast_time":2.5,"duration":0.0,"travel_time":1.2,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.08,"execute_percent":12},
	{"id":"thunder","name":"落雷","cost":0,"cooldown":14,"cast_time":0.9,"duration":0.0,"travel_time":0.0,"power":88,"power_per_site":12,"max_sites":3,"damage_fraction":0.0,"execute_percent":0},
	{"id":"meteor","name":"陨星","cost":60,"cooldown":24,"cast_time":2.2,"duration":0.0,"travel_time":1.1,"power":141,"power_per_site":24,"max_sites":2,"damage_fraction":0.0,"execute_percent":0},
	{"id":"soulmist","name":"魂雾术","cost":30,"cooldown":30,"cast_time":0.0,"duration":16.0,"travel_time":0.0,"power":0,"power_per_site":0,"max_sites":0,"damage_fraction":0.0,"execute_percent":0}
]
