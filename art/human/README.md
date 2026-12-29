# Human unit animation bundle

These atlases keep the project's Tiny Swords pixel language and transparent
background. Each file is a single horizontal strip; the frame size is 192x192
for warrior, archer, monk, and pawn, and 320x320 for lancer.

`human_roster_regenerated.png` is the regenerated 4x4 overview sheet for the
human units and buildings. It is a reference sheet rather than a runtime atlas.

- `*_move.png`: the existing run animation, copied without resampling.
- `*_attack.png`: the existing attack animation (warrior combines attack1 and
  attack2 into one strip).
- `*_death.png`: eight derived frames: standing, recoil, stumble, kneel,
  fall, side fall, ground impact, and a dim final pose. The foot anchor remains
  stable so it can be played at 10 fps in the world renderer.

The four `art/0` through `art/3` folders also receive matching `*_death.png`
atlases so every team colour can play the same death action. The original
Tiny Swords source atlases remain unchanged.
