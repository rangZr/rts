from PIL import Image
import os
for race in ['elf','orc','undead']:
    for name in ['pawn_run.png','pawn_interact_pickaxe.png','pawn_death.png']:
        p=os.path.join('art',race,name)
        im=Image.open(p)
        print(p, im.size, im.mode, 'alpha extrema', im.split()[3].getextrema())
