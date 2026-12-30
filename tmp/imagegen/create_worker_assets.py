import os, math, json
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
# When launched from the project, keep paths explicit and local.
ROOT = os.getcwd()

OUT = {
    'elf': os.path.join(ROOT, 'art', 'elf'),
    'orc': os.path.join(ROOT, 'art', 'orc'),
    'undead': os.path.join(ROOT, 'art', 'undead'),
}
for path in OUT.values():
    if not os.path.isdir(path): os.makedirs(path)

S = 96
SCALE = 2
FRAME_COUNT = 6
DEATH_COUNT = 8

COMMON = {
    'outline': '#182034',
    'outline2': '#26304a',
    'shadow': (11, 24, 48, 115),
    'white': '#f5e7c8',
}
PAL = {
    'elf': {
        'bark_d': '#4b2d24', 'bark': '#875136', 'bark_l': '#bc7a4d',
        'leaf_d': '#28523c', 'leaf': '#4d8b49', 'leaf_l': '#88b64c',
        'cloth_d': '#214633', 'cloth': '#3f8c5d', 'cloth_l': '#78ba6c',
        'satchel': '#a98a5f', 'wood': '#8f6039', 'metal': '#c4d0cf',
        'skin': '#d8a16b', 'eye': '#17223b'
    },
    'orc': {
        'skin_d': '#5d2c27', 'skin': '#a54c37', 'skin_l': '#d2724b',
        'apron_d': '#3c2930', 'apron': '#815343', 'apron_l': '#b47b52',
        'leather': '#4a302c', 'leather_l': '#9a6747', 'hair': '#34283a',
        'wood': '#8f5f3e', 'metal': '#c4d0cf', 'tusk': '#f0d9a8',
        'eye': '#182034', 'gold': '#d9ae52'
    },
    'undead': {
        'bone_d': '#675263', 'bone': '#b9aeb1', 'bone_l': '#eee0ce',
        'cloak_d': '#25233f', 'cloak': '#4b3b65', 'cloak_l': '#705995',
        'soul_d': '#54287b', 'soul': '#b96bff', 'soul_l': '#f2b1ff',
        'wood': '#73533e', 'metal': '#b5bdc6', 'belt': '#b29255',
        'eye': '#211a36'
    }
}


def color(c, alpha=255):
    if isinstance(c, tuple):
        if len(c) == 4:
            return (c[0], c[1], c[2], alpha if alpha != 255 else c[3])
        return c
    s = c.lstrip('#')
    if len(s) == 6:
        return (int(s[0:2],16), int(s[2:4],16), int(s[4:6],16), alpha)
    if len(s) == 8:
        return (int(s[0:2],16), int(s[2:4],16), int(s[4:6],16), int(s[6:8],16))
    return c


def rect(d, box, fill, outline=None, width=1):
    d.rectangle(tuple(int(round(v)) for v in box), fill=color(fill), outline=color(outline) if outline else None)


def ellipse(d, box, fill, outline=None, width=1):
    d.ellipse(tuple(int(round(v)) for v in box), fill=color(fill), outline=color(outline) if outline else None)


def poly(d, pts, fill, outline=None, width=1):
    points = [(int(round(x)), int(round(y))) for x,y in pts]
    d.polygon(points, fill=color(fill))
    if outline:
        d.line(points + [points[0]], fill=color(outline), width=width)


def line(d, pts, fill, width=1):
    d.line([(int(round(x)), int(round(y))) for x,y in pts], fill=color(fill), width=width)


def shadow(d, x, y):
    ellipse(d, (x-15, y-4, x+15, y+2), COMMON['shadow'])
    ellipse(d, (x-9, y-2, x+9, y+1), (14, 29, 54, 80))


def phase_values(frame, state):
    if state == 'run':
        bob = [1, 0, -1, 0, 1, 2][frame % 6]
        leg = [3, 1, -3, -1, 2, 4][frame % 6]
        arm = [-3, -1, 2, 4, 1, -2][frame % 6]
        return bob, leg, arm
    if state == 'interact':
        bob = [1, 0, 0, 1, 1, 0][frame % 6]
        leg = [0, 1, 0, -1, 0, 1][frame % 6]
        arm = [-6, -2, 5, 8, 3, -3][frame % 6]
        return bob, leg, arm
    return 0, 0, 0


def draw_elf(d, frame=0, state='idle', tool='', carry=''):
    p = PAL['elf']; bob, leg, arm = phase_values(frame, state)
    x = 48
    y = bob
    shadow(d, x, 90)
    # legs and shoes
    left_x = x - 7 + (leg if state == 'run' else 0)
    right_x = x + 7 - (leg if state == 'run' else 0)
    poly(d, [(left_x-4,66+y),(left_x+4,66+y),(left_x+3,84+y),(left_x-5,84+y)], p['bark'], COMMON['outline'], 2)
    poly(d, [(right_x-4,66+y),(right_x+4,66+y),(right_x+5,84+y),(right_x-3,84+y)], p['bark'], COMMON['outline'], 2)
    rect(d, (left_x-6,82+y,left_x+5,87+y), p['bark_d'], COMMON['outline'], 2)
    rect(d, (right_x-4,82+y,right_x+7,87+y), p['bark_d'], COMMON['outline'], 2)
    rect(d, (left_x-2,69+y,left_x+1,80+y), p['bark_l'])
    rect(d, (right_x+1,69+y,right_x+3,80+y), p['bark_l'])
    # tunic and belt
    poly(d, [(x-15,46+y),(x+13,46+y),(x+16,70+y),(x+7,75+y),(x-10,73+y),(x-16,68+y)], p['cloth'], COMMON['outline'], 3)
    poly(d, [(x-11,50+y),(x+5,49+y),(x+10,67+y),(x-8,68+y)], p['cloth_l'])
    rect(d, (x-15,65+y,x+15,70+y), p['cloth_d'], COMMON['outline'], 2)
    rect(d, (x-4,66+y,x+7,68+y), p['satchel'], p['bark_d'], 1)
    # satchel at back
    ellipse(d, (x-17,52+y,x-7,66+y), p['satchel'], COMMON['outline'], 2)
    line(d, [(x-13,53+y),(x-5,69+y)], p['bark_d'], 2)
    # arms swing or tool interaction
    la = arm if state == 'run' else 0
    ra = -arm if state == 'run' else arm
    line(d, [(x-13,50+y),(x-21-la/2,61+y),(x-18-la,67+y)], p['bark'], 6)
    line(d, [(x+12,50+y),(x+20+ra/2,60+y),(x+18+ra,67+y)], p['bark'], 6)
    ellipse(d, (x-23-la,64+y,x-16-la,71+y), p['bark_l'], COMMON['outline'], 1)
    ellipse(d, (x+15+ra,64+y,x+22+ra,71+y), p['bark_l'], COMMON['outline'], 1)
    # carry items
    if carry == 'gold':
        ellipse(d, (x-10,57+y,x+10,71+y), p['gold'] if 'gold' in p else '#d6ad50', COMMON['outline'], 2)
        rect(d, (x-6,60+y,x+6,65+y), '#e8cc75')
    elif carry == 'wood':
        line(d, [(x-12,58+y),(x+13,68+y)], p['bark_d'], 7)
        rect(d, (x-9,55+y,x+10,60+y), p['bark_l'], p['bark_d'], 1)
        line(d, [(x-7,56+y),(x-11,52+y)], p['leaf'], 2)
    elif carry == 'meat':
        ellipse(d, (x-10,57+y,x+11,70+y), '#a86150', COMMON['outline'], 2)
        line(d, [(x-5,60+y),(x+4,67+y)], '#e4a06b', 2)
    # neck
    rect(d, (x-6,40+y,x+7,49+y), p['bark'], COMMON['outline'], 2)
    # head / bark mask
    ellipse(d, (x-16,25+y,x+16,52+y), p['bark'], COMMON['outline'], 3)
    ellipse(d, (x-11,30+y,x+11,49+y), p['bark_l'])
    poly(d, [(x-14,31+y),(x-18,27+y),(x-15,23+y),(x-10,28+y)], p['leaf'], COMMON['outline'], 2)
    poly(d, [(x+12,31+y),(x+18,27+y),(x+15,23+y),(x+10,29+y)], p['leaf'], COMMON['outline'], 2)
    # leaf crown and twig tips
    poly(d, [(x-12,29+y),(x-16,22+y),(x-10,17+y),(x-5,23+y),(x,15+y),(x+5,23+y),(x+13,18+y),(x+12,30+y)], p['leaf'], COMMON['outline'], 2)
    poly(d, [(x-8,25+y),(x-6,19+y),(x-1,24+y),(x+4,18+y),(x+9,26+y)], p['leaf_l'])
    line(d, [(x-1,19+y),(x+1,11+y)], p['bark_d'], 2)
    line(d, [(x+7,23+y),(x+13,15+y)], p['bark_d'], 2)
    # face
    ellipse(d, (x-8,35+y,x-3,40+y), p['eye'])
    ellipse(d, (x+4,35+y,x+9,40+y), p['eye'])
    rect(d, (x-7,36+y,x-5,37+y), '#d9f2ae')
    rect(d, (x+5,36+y,x+7,37+y), '#d9f2ae')
    line(d, [(x-4,44+y),(x+4,44+y)], p['bark_d'], 1)
    # bark cracks
    line(d, [(x-12,38+y),(x-9,41+y)], p['bark_d'], 1)
    line(d, [(x+11,31+y),(x+8,35+y)], p['bark_d'], 1)
    # tool / action pose
    if tool:
        draw_tool(d, p, tool, x, y, state, frame, species='elf')


def draw_orc(d, frame=0, state='idle', tool='', carry=''):
    p = PAL['orc']; bob, leg, arm = phase_values(frame, state)
    x = 48; y = bob
    shadow(d, x, 90)
    left_x = x - 7 + (leg if state == 'run' else 0)
    right_x = x + 7 - (leg if state == 'run' else 0)
    # heavy legs and boots
    poly(d, [(left_x-5,67+y),(left_x+4,65+y),(left_x+5,84+y),(left_x-7,86+y)], p['skin'], COMMON['outline'], 3)
    poly(d, [(right_x-4,65+y),(right_x+5,67+y),(right_x+7,86+y),(right_x-5,84+y)], p['skin'], COMMON['outline'], 3)
    rect(d, (left_x-8,82+y,left_x+5,88+y), p['leather'], COMMON['outline'], 2)
    rect(d, (right_x-5,82+y,right_x+8,88+y), p['leather'], COMMON['outline'], 2)
    rect(d, (left_x-2,69+y,left_x+1,80+y), p['skin_l'])
    rect(d, (right_x+1,69+y,right_x+4,80+y), p['skin_l'])
    # apron / chest
    poly(d, [(x-16,47+y),(x+15,47+y),(x+18,71+y),(x+7,76+y),(x-9,75+y),(x-18,69+y)], p['apron'], COMMON['outline'], 3)
    poly(d, [(x-10,51+y),(x+8,50+y),(x+10,69+y),(x-7,69+y)], p['apron_l'])
    rect(d, (x-16,65+y,x+16,70+y), p['apron_d'], COMMON['outline'], 2)
    rect(d, (x-2,65+y,x+4,68+y), p['gold'], p['leather'], 1)
    # tool belt and satchel
    ellipse(d, (x+11,53+y,x+20,67+y), p['leather_l'], COMMON['outline'], 2)
    line(d, [(x-11,55+y),(x+17,58+y)], p['leather'], 2)
    # arms
    la = arm if state == 'run' else 0
    ra = -arm if state == 'run' else arm
    line(d, [(x-14,51+y),(x-23-la/2,61+y),(x-18-la,69+y)], p['skin'], 9)
    line(d, [(x+14,51+y),(x+23+ra/2,61+y),(x+18+ra,69+y)], p['skin'], 9)
    ellipse(d, (x-23-la,66+y,x-15-la,73+y), p['skin_l'], COMMON['outline'], 2)
    ellipse(d, (x+15+ra,66+y,x+23+ra,73+y), p['skin_l'], COMMON['outline'], 2)
    # carry items
    if carry == 'gold':
        ellipse(d, (x-11,57+y,x+11,71+y), p['gold'], COMMON['outline'], 2)
        rect(d, (x-5,59+y,x+6,64+y), '#f1cf74')
    elif carry == 'wood':
        line(d, [(x-13,58+y),(x+12,68+y)], p['wood'], 8)
        rect(d, (x-8,55+y,x+8,60+y), p['apron_l'], p['leather'], 1)
    elif carry == 'meat':
        ellipse(d, (x-11,56+y,x+12,71+y), '#a75c4b', COMMON['outline'], 2)
        rect(d, (x-3,59+y,x+6,64+y), '#e7a07a')
    # neck / head
    rect(d, (x-8,40+y,x+8,50+y), p['skin'], COMMON['outline'], 2)
    poly(d, [(x-17,29+y),(x-12,23+y),(x+12,22+y),(x+18,30+y),(x+15,49+y),(x+8,55+y),(x-10,53+y),(x-18,45+y)], p['skin'], COMMON['outline'], 3)
    poly(d, [(x-14,29+y),(x-8,25+y),(x+5,26+y),(x+13,30+y),(x+9,36+y),(x-11,35+y)], p['skin_l'])
    # mohawk and ears
    poly(d, [(x-9,27+y),(x-6,17+y),(x-2,24+y),(x+2,14+y),(x+6,24+y),(x+12,18+y),(x+11,29+y)], p['hair'], COMMON['outline'], 2)
    poly(d, [(x-16,33+y),(x-23,29+y),(x-20,40+y),(x-15,40+y)], p['skin'], COMMON['outline'], 2)
    poly(d, [(x+16,33+y),(x+23,29+y),(x+20,40+y),(x+15,40+y)], p['skin'], COMMON['outline'], 2)
    # face, brows, tusks
    rect(d, (x-12,34+y,x-2,37+y), p['skin_d'])
    rect(d, (x+2,34+y,x+12,37+y), p['skin_d'])
    ellipse(d, (x-8,36+y,x-3,41+y), p['eye'])
    ellipse(d, (x+3,36+y,x+8,41+y), p['eye'])
    rect(d, (x-8,37+y,x-6,38+y), '#e6aa52')
    rect(d, (x+5,37+y,x+7,38+y), '#e6aa52')
    poly(d, [(x-9,44+y),(x-5,49+y),(x-2,44+y)], p['tusk'], COMMON['outline'], 1)
    poly(d, [(x+3,44+y),(x+6,49+y),(x+10,44+y)], p['tusk'], COMMON['outline'], 1)
    line(d, [(x-4,43+y),(x+4,43+y)], p['skin_d'], 2)
    if tool:
        draw_tool(d, p, tool, x, y, state, frame, species='orc')


def draw_undead(d, frame=0, state='idle', tool='', carry=''):
    p = PAL['undead']; bob, leg, arm = phase_values(frame, state)
    x = 48; y = bob
    shadow(d, x, 90)
    left_x = x - 6 + (leg if state == 'run' else 0)
    right_x = x + 6 - (leg if state == 'run' else 0)
    # tattered legs
    poly(d, [(left_x-4,67+y),(left_x+3,67+y),(left_x+3,84+y),(left_x-6,87+y)], p['bone'], COMMON['outline'], 2)
    poly(d, [(right_x-3,67+y),(right_x+4,67+y),(right_x+6,87+y),(right_x-3,84+y)], p['bone'], COMMON['outline'], 2)
    rect(d, (left_x-7,84+y,left_x+4,88+y), p['cloak_d'], COMMON['outline'], 2)
    rect(d, (right_x-4,84+y,right_x+7,88+y), p['cloak_d'], COMMON['outline'], 2)
    # ragged cloak body
    poly(d, [(x-15,45+y),(x+14,45+y),(x+18,70+y),(x+11,77+y),(x+6,73+y),(x+1,80+y),(x-5,74+y),(x-12,78+y),(x-18,70+y)], p['cloak'], COMMON['outline'], 3)
    poly(d, [(x-10,51+y),(x+8,50+y),(x+10,69+y),(x+4,72+y),(x,67+y),(x-7,72+y)], p['cloak_l'])
    rect(d, (x-12,63+y,x+12,68+y), p['cloak_d'], COMMON['outline'], 2)
    # soul flame in chest
    poly(d, [(x,52+y),(x-5,61+y),(x,66+y),(x+6,61+y)], p['soul'], p['soul_d'], 2)
    poly(d, [(x,55+y),(x-2,61+y),(x+1,63+y),(x+3,59+y)], p['soul_l'])
    # arms
    la = arm if state == 'run' else 0
    ra = -arm if state == 'run' else arm
    line(d, [(x-13,51+y),(x-22-la/2,61+y),(x-18-la,69+y)], p['bone'], 5)
    line(d, [(x+13,51+y),(x+22+ra/2,61+y),(x+18+ra,69+y)], p['bone'], 5)
    ellipse(d, (x-21-la,67+y,x-15-la,73+y), p['bone_l'], COMMON['outline'], 1)
    ellipse(d, (x+15+ra,67+y,x+21+ra,73+y), p['bone_l'], COMMON['outline'], 1)
    # carry items
    if carry == 'gold':
        ellipse(d, (x-10,57+y,x+10,71+y), p['belt'], COMMON['outline'], 2)
        rect(d, (x-5,60+y,x+5,64+y), '#e3c76b')
    elif carry == 'wood':
        line(d, [(x-12,58+y),(x+12,68+y)], p['wood'], 7)
        rect(d, (x-8,56+y,x+7,61+y), p['cloak_l'], p['cloak_d'], 1)
    elif carry == 'meat':
        ellipse(d, (x-10,57+y,x+11,71+y), '#925343', COMMON['outline'], 2)
        rect(d, (x-3,60+y,x+5,64+y), '#d68c70')
    # hood and skull
    poly(d, [(x-18,44+y),(x-18,28+y),(x-10,19+y),(x+10,19+y),(x+18,28+y),(x+18,44+y),(x+10,51+y),(x-10,51+y)], p['cloak'], COMMON['outline'], 3)
    poly(d, [(x-13,37+y),(x-10,28+y),(x+10,28+y),(x+13,37+y),(x+8,48+y),(x-8,48+y)], p['bone'], COMMON['outline'], 2)
    rect(d, (x-7,31+y,x-2,37+y), p['eye'])
    rect(d, (x+2,31+y,x+7,37+y), p['eye'])
    rect(d, (x-1,36+y,x+1,42+y), p['bone_d'])
    line(d, [(x-7,44+y),(x+7,44+y)], p['bone_d'], 1)
    rect(d, (x-5,44+y,x-3,47+y), p['bone_d'])
    rect(d, (x+2,44+y,x+4,47+y), p['bone_d'])
    # hood highlights and string
    line(d, [(x-15,27+y),(x-10,22+y),(x-5,20+y)], p['cloak_l'], 2)
    line(d, [(x+13,27+y),(x+10,22+y),(x+5,20+y)], p['cloak_d'], 2)
    rect(d, (x-8,50+y,x+9,53+y), p['belt'], COMMON['outline'], 1)
    if tool:
        draw_tool(d, p, tool, x, y, state, frame, species='undead')


def draw_tool(d, p, tool, x, y, state, frame, species='elf'):
    # Tool positions form an obvious repeated harvesting action. The generated
    # sprites remain small and readable at the game's native world scale.
    swing = [-5, -2, 3, 7, 4, -1][frame % 6] if state == 'interact' else 0
    side = 1
    hand_x = x + 16 + swing
    hand_y = y + 68
    if tool == 'hammer':
        line(d, [(hand_x-4,hand_y),(hand_x+8,hand_y-20-swing)], p.get('wood','#8f6039'), 3)
        rect(d, (hand_x+5,hand_y-24-swing,hand_x+14,hand_y-18-swing), p.get('metal','#c4d0cf'), p.get('outline',COMMON['outline']), 1)
    elif tool == 'axe':
        line(d, [(hand_x-4,hand_y),(hand_x+7,hand_y-20-swing)], p.get('wood','#8f6039'), 3)
        poly(d, [(hand_x+5,hand_y-23-swing),(hand_x+14,hand_y-19-swing),(hand_x+10,hand_y-13-swing)], p.get('metal','#c4d0cf'), COMMON['outline'], 1)
    elif tool == 'pickaxe':
        line(d, [(hand_x-5,hand_y),(hand_x+8,hand_y-23-swing)], p.get('wood','#8f6039'), 3)
        line(d, [(hand_x+3,hand_y-24-swing),(hand_x+15,hand_y-20-swing)], p.get('metal','#c4d0cf'), 3)
        line(d, [(hand_x+3,hand_y-24-swing),(hand_x+1,hand_y-18-swing)], p.get('metal','#c4d0cf'), 2)
    elif tool == 'knife':
        line(d, [(hand_x-3,hand_y),(hand_x+8,hand_y-12-swing)], p.get('wood','#8f6039'), 3)
        poly(d, [(hand_x+6,hand_y-14-swing),(hand_x+15,hand_y-17-swing),(hand_x+11,hand_y-10-swing)], p.get('metal','#c4d0cf'), COMMON['outline'], 1)


def render_character(race, frame, state='idle', tool='', carry=''):
    im = Image.new('RGBA', (S,S), (0,0,0,0))
    d = ImageDraw.Draw(im)
    if race == 'elf': draw_elf(d, frame, state, tool, carry)
    elif race == 'orc': draw_orc(d, frame, state, tool, carry)
    else: draw_undead(d, frame, state, tool, carry)
    return im


def render_death(race, frame):
    base = render_character(race, 0, 'idle')
    angle = [0, 8, 20, 38, 58, 76, 90, 90][frame]
    rot = base.rotate(angle, resample=Image.NEAREST, expand=False)
    # move the falling body downward as the action progresses
    canvas = Image.new('RGBA', (S,S), (0,0,0,0))
    dy = [0, 0, 2, 4, 8, 12, 18, 22][frame]
    canvas.paste(rot, (0, dy), rot)
    d = ImageDraw.Draw(canvas)
    if frame >= 4:
        # dust / leaves / soul motes, kept as crisp pixel clusters
        if race == 'elf':
            for px,py in [(18,79),(25,72),(73,78),(80,70)]:
                rect(d, (px,py,px+2,py+2), PAL['elf']['leaf_l'])
        elif race == 'orc':
            for px,py in [(19,80),(27,74),(74,79),(82,72)]:
                rect(d, (px,py,px+2,py+2), PAL['orc']['gold'])
        else:
            for px,py in [(22,77),(30,70),(72,76),(79,69)]:
                rect(d, (px,py,px+2,py+2), PAL['undead']['soul_l'])
    if frame >= 5:
        alpha = [255,255,255,255,220,180,120,55][frame]
        canvas.putalpha(canvas.split()[3].point(lambda a: int(a*alpha/255)))
    return canvas


def sheet(race, state='run', tool='', carry='', count=FRAME_COUNT):
    out = Image.new('RGBA', (S*count,S), (0,0,0,0))
    for i in range(count):
        frame = render_character(race, i, state, tool, carry)
        out.paste(frame, (S*i,0), frame)
    return out.resize((S*SCALE*count,S*SCALE), Image.NEAREST)


def death_sheet(race):
    out = Image.new('RGBA', (S*DEATH_COUNT,S), (0,0,0,0))
    for i in range(DEATH_COUNT):
        fr = render_death(race,i)
        out.paste(fr, (S*i,0), fr)
    return out.resize((S*SCALE*DEATH_COUNT,S*SCALE), Image.NEAREST)


def save_png(race, name, image):
    path = os.path.join(OUT[race], name + '.png')
    image.save(path, 'PNG', optimize=False)

for race in ['elf','orc','undead']:
    save_png(race, 'pawn_idle', sheet(race, 'idle'))
    save_png(race, 'pawn_run', sheet(race, 'run'))
    save_png(race, 'pawn_move', sheet(race, 'run'))
    save_png(race, 'pawn_attack', sheet(race, 'interact', 'hammer'))
    for tool in ['axe','pickaxe','knife','hammer']:
        save_png(race, 'pawn_interact_' + tool, sheet(race, 'interact', tool))
        save_png(race, 'pawn_run_' + tool, sheet(race, 'run', tool))
    save_png(race, 'pawn_run_gold', sheet(race, 'run', '', 'gold'))
    save_png(race, 'pawn_run_wood', sheet(race, 'run', '', 'wood'))
    save_png(race, 'pawn_run_meat', sheet(race, 'run', '', 'meat'))
    save_png(race, 'pawn_death', death_sheet(race))
    manifest = {
        'race': race,
        'frame_size': '192x192',
        'fps': 10,
        'actions': {
            'idle': 6, 'run': 6, 'run_hammer': 6, 'run_axe': 6,
            'run_pickaxe': 6, 'run_knife': 6, 'run_gold': 6,
            'run_wood': 6, 'run_meat': 6, 'interact_axe': 6,
            'interact_pickaxe': 6, 'interact_knife': 6,
            'interact_hammer': 6, 'death': 8
        },
        'source': 'original locally authored pixel-art worker sprites',
        'style': 'project-native nearest-neighbour pixel art, transparent background'
    }
    with open(os.path.join(OUT[race], 'manifest.json'), 'w') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)
        f.write('\n')
print('generated', len(['elf','orc','undead'])*14, 'sprite sheets')









