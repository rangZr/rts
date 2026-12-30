from PIL import Image
src=Image.open('art/0/pawn_run.png').convert('RGBA')
src.crop((0,0,192,192)).save('tmp/imagegen/human_worker_reference.png')
print(src.size)
