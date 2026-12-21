@tool
extends RefCounted

const ROWS := [
	{"id":"human","race":0,"name":"人类","roster":["human_spearman","human_shieldguard","human_gunner","human_knight","human_witch","human_tank","human_priest","human_colossus"],"hero":"human_lord","techs":["human_engineering","human_military_discipline","human_royalty"],"landmarks":["human_ironworks","human_knight_order","human_royal_court","human_cathedral"]},
	{"id":"elf_legacy","race":1,"name":"精灵","roster":["legacy_elf_sword","legacy_elf_bow","legacy_elf_spear","legacy_elf_monk","legacy_elf_mage","legacy_elf_raider","legacy_elf_tree","legacy_elf_deer"],"hero":"legacy_elf_lord","techs":["legacy_arcana"],"landmarks":["elf_moonwell","elf_lifetree","elf_stargrove","elf_thornspire"]},
	{"id":"orc_legacy","race":2,"name":"兽族","roster":["legacy_orc_sword","legacy_orc_bow","legacy_orc_spear","legacy_orc_monk","legacy_orc_mage","legacy_orc_raider","legacy_orc_shaman","legacy_orc_rhino"],"hero":"legacy_orc_lord","techs":["legacy_arcana"],"landmarks":["orc_warbanner","orc_ancestral_fire","orc_bloodforge","orc_warchief_hall"]},
	{"id":"undead_legacy","race":3,"name":"亡灵","roster":["legacy_undead_sword","legacy_undead_bow","legacy_undead_spear","legacy_undead_monk","legacy_undead_mage","legacy_undead_raider","legacy_undead_necromancer","legacy_undead_dragon"],"hero":"legacy_undead_lord","techs":["legacy_arcana"],"landmarks":["undead_soulforge","undead_crypt","undead_necropolis","undead_soulwell"]}
]
