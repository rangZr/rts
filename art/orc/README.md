# Orc unit animation sheets

These five 2D sprite families cover the race-2 units used by the simulation:

- `warrior_*`: sword units and raiders
- `archer_*`: bow units (the orc hunter uses throwing axes)
- `lancer_*`: spear units
- `monk_*`: monks and mages (war shaman)
- `pawn_*`: workers

Every sheet is a transparent PNG with six 192×192 frames arranged horizontally
at 10 fps. The action names keep the renderer's existing keys:
`run`, `attack1`, `shoot`, `right_attack`, `heal`, `interact_hammer`, and
`death`. `game/actors.gd` selects this directory for race 2 and falls back to
the original team-colour sheets if an optional file is missing.

The silhouettes and palette were generated from the supplied orc reference and
the project's existing dark-outline pixel-art style. The 3×6 source atlases
were sliced with [`tools/slice_orc_atlas.ps1`](../../tools/slice_orc_atlas.ps1)
using nearest-neighbour scaling and alpha-bound cropping.
