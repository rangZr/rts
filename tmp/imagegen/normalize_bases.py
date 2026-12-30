from PIL import Image
for name in ['tree_spirit_base','orc_worker_base','undead_worker_base']:
    p='output/imagegen/'+name+'.png'
    out='tmp/imagegen/'+name+'_normalized.png'
    im=Image.open(p)
    im.load()
    if im.mode != 'RGBA': im=im.convert('RGBA')
    im.save(out, 'PNG')
    print(out)
