from PIL import Image
im=Image.open('output/imagegen/tree_spirit_run_strip.png'); im.load(); a=im.split()[3]
print('alpha extrema',a.getextrema(),'bbox',a.getbbox())
# print counts of alpha bins and pixels from border
bins=[0]*11
for y in range(im.size[1]):
  for x in range(im.size[0]):
    av=a.getpixel((x,y)); bins[min(10,av//26)] += 1
print('bins',bins)
for p in [(0,500),(50,500),(100,500),(200,500),(300,500),(500,500),(700,500),(1000,500),(1400,500)]: print(p,im.getpixel(p))
