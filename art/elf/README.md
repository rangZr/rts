# Elf unit sprite sheets

These sheets are derived from the supplied `exec-d5ea1230-8b8f-4b30-94a6-0d6e39287fed.png` roster image and follow the project's 192 px unit cell.

Each unit has three horizontal strips:

| file suffix | frames | size | playback |
| --- | ---: | ---: | --- |
| `_run` | 6 | 1152×192 | loop at 10 fps |
| `_attack` | 4 | 768×192 | play once at 10 fps |
| `_death` | 4 | 768×192 | play once at 10 fps, hold the last frame |

For inspection or tools that expect the reference layout, `{unit}_atlas.png`
is also provided as a 4×3 sheet (768×576): run in row 1, attack in row 2,
death in row 3. The runtime uses the horizontal strips so it can keep the
project's existing Sprite2D frame helper unchanged.

Units are `swordsman`, `ranger`, `mage`, `rogue`, `guardian`, `druid`, `treant`, `stag`, and `priest`. The source roster and repeatable generation script are kept in the repository so that the sheets can be regenerated after a source-image update:

```powershell
pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File tools/generate_elf_sprite_sheets.ps1
pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File tools/build_elf_atlases.ps1
```

The generator uses nearest-neighbour sampling, transparent pixels, a shared foot baseline, broad color masses, and continuous cyan attack trails. Death frames use one continuous ground shadow instead of scattered particles, keeping the set readable at the game's zoom level.
