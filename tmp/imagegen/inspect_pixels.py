from PIL import Image
im=Image.open('output/imagegen/tree_spirit_run_strip.png')
im.load()
print(im.mode, im.size)
for p in [(0,0),(10,500),(100,500),(256,0),(512,512),(120,600),(150,600)]:
    print(p, im.getpixel(p))
