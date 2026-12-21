# P0 原始工作区

工程 D:\gameMake\rts 已有 main 分支，跟踪 origin/main。当前源码 5d02702。执行 git init 保留历史，标签 v0.6.0-pre-refactor 指向该源码，开发分支 codex/last-tide-modular。原始工作区中 .gitignore 已修改，art/、build/、docs/last-tide/packs/ 尚未跟踪。这些用户文件保留原样，不纳入重构提交。

备份 D:\gameMake\rts-backup-20261222-053137 包括 .git 和 .godot。备份完成后逐一核对 4569 个文件的 SHA-256，共 1,024,890,417 字节。恢复原工作区时以完整备份为准，标签用于源码回滚。

引擎 4.7.2.stable.official.ed1daf0bf 来自 PATH 的 godot。GODOT_BIN 为空。未变更 PATH。python.exe 为商店占位入口，首次探测退出 9009。使用 py -3 指向 Python 3.14.0，验收使用进程内别名。检查调用关系时 PowerShell 不支持大括号文件列表，改用显式文件路径后退出 0。

## 原始 .gitignore

```text
# Godot 4+ specific ignores
.godot/
/android/
```

## 工程规模

match.gd 2177 行、main.gd 1101 行、hud.gd 1094 行、actors.gd 938 行、tactics.gd 666 行。

初始 Get-ChildItem tests -Filter *.gd 共 21 项。

- acceptance_requirements.gd
- grass.gd
- inputs.gd
- lan.gd
- landmark_selection.gd
- menu_flow.gd
- production_cards.gd
- race_card_input.gd
- races.gd
- resource_points.gd
- room_ui.gd
- simulation.gd
- training.gd
- ui_wall_removed.gd
- undead_build.gd
- unit_art_assets.gd
- v2_data.gd
- v2_economy.gd
- v2_human.gd
- v2_verdict.gd
- walls.gd

## 素材

art 下 1574 个文件，共 402,253,094 字节。

目录 | 文件 | 字节
--- | ---: | ---:
0 | 490 | 32438947
1 | 114 | 569199
2 | 114 | 570766
3 | 114 | 569694
4 | 16 | 78044
elf | 102 | 17499195
external | 56 | 115218118
generated_units | 45 | 4362254
human | 38 | 8502710
magic | 40 | 91826
orc | 42 | 15762568
sea | 107 | 22437339
sound | 30 | 4427912
sucai | 116 | 171666974
type | 2 | 7317745
ui | 44 | 119398
world | 104 | 620405
