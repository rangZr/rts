# -*- coding: utf-8 -*-
from pathlib import Path

replacements = {
    'game/content/visuals.gd': [
        ('''\tvar prefix=str(team)+"/"\n\tif race==3:prefix="undead/"\n\tif race==2:prefix="orc/"\n''', '''\tvar prefix=str(team)+"/"\n\tif race==3:prefix="undead/"\n\tif race==2:prefix="orc/"\n\tif race==1:prefix="elf/"\n'''),
    ],
    'game/presentation/render/unit_renderer.gd': [
        ('''\tif race==1 and kind!="worker":\n\t\tkey="elf/"+elf_unit_name(kind)+"_death"\n\t\tframe_count=4\n\t\tduration=0.4\n\telif race==2:\n''', '''\tif kind=="worker" and race in [1,2,3]:\n\t\tvar worker_prefix=["","elf/","orc/","undead/"][race]\n\t\tvar worker_key=worker_prefix+"pawn_death"\n\t\tif ResourceLoader.exists("res://art/"+worker_key+".png"):\n\t\t\tkey=worker_key\n\t\t\tframe_count=8\n\t\t\tduration=0.8\n\telif race==1:\n\t\tkey="elf/"+elf_unit_name(kind)+"_death"\n\t\tframe_count=4\n\t\tduration=0.4\n\telif race==2:\n'''),
    ],
    'game/rules.gd': [
        ('''const WORK := ["wood","mine","farm","market"]\n''', '''const WORK := ["wood","mine","farm","market"]\nconst WORKER_NAMES := ["农民","树灵","蛮匠","魂奴"]\n'''),
        ('''static func race_unit_name(race:int,k:String)->String:\n\tvar unit=Catalog.unit_for(race,k)\n\treturn unit.name if unit!=null else NAME.get(k,k)\n''', '''static func race_unit_name(race:int,k:String)->String:\n\tif k=="worker" and race>=0 and race<WORKER_NAMES.size():return WORKER_NAMES[race]\n\tvar unit=Catalog.unit_for(race,k)\n\treturn unit.name if unit!=null else NAME.get(k,k)\n'''),
    ],
    'game/domain/systems/economy_system.gd': [
        ('''\tif t.id==state.viewer:state.notice(("农民" if t.race==0 else "牧兽工")+"自动加入队列",t.id)\n''', '''\tif t.id==state.viewer:state.notice(state.spawn.unit_label(t,"worker")+"自动加入队列",t.id)\n'''),
    ],
    'game/presentation/hud/unit_panel.gd': [
        ('''\t\thud.label(Paint.R.NAME.get(object_kind,object_kind if object_kind!="" else Zh.TARGET)+"   ·   "+faction,Vector2(217,628),19,colour)\n''', '''\t\tvar object_name=hud.game.unit_label(hud.home,"worker") if object_kind=="worker" else Paint.R.NAME.get(object_kind,object_kind if object_kind!="" else Zh.TARGET)\n\t\thud.label(object_name+"   ·   "+faction,Vector2(217,628),19,colour)\n'''),
    ],
    'game/content/text/world_zh.gd': [
        ('''\t"worker": "居民",\n''', '''\t"worker": "农民",\n'''),
    ],
    'game/content/text/zh_cn.gd': [
        ('''const AUTOMATION_TEXT="左键放置，Shift 连建，右键取消。居民自动施工、搬运和修理。"''', '''const AUTOMATION_TEXT="左键放置，Shift 连建，右键取消。各族工人自动施工、搬运和修理。"'''),
    ],
}

for rel, pairs in replacements.items():
    path = Path(rel)
    text = path.read_text(encoding='utf-8-sig')
    for old, new in pairs:
        if old not in text:
            raise SystemExit(f'anchor not found in {rel}: {old!r}')
        text = text.replace(old, new, 1)
    path.write_text(text, encoding='utf-8', newline='')
print('patched renderer, worker names, and automation text')

