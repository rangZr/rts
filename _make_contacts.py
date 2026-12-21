from PIL import Image,ImageDraw
from pathlib import Path
src=Path(r'C:\Users\13753\.codex\generated_images')
out=Path(r'D:\gameMake\rts\_tmp_contact')
out.mkdir(exist_ok=True)
for d in [p for p in src.iterdir() if p.is_dir()]:
    imgs=[]
    for p in d.glob('*.png'):
        try:
            im=Image.open(p).convert('RGB'); im.thumbnail((160,120)); canvas=Image.new('RGB',(180,150),'white'); x=(180-im.width)//2; y=5+(120-im.height)//2; canvas.paste(im,(x,y)); ImageDraw.Draw(canvas).text((4,128),p.name[:26],fill='black'); imgs.append(canvas)
        except: pass
    if imgs:
        cols=4; rows=(len(imgs)+cols-1)//cols
        sheet=Image.new('RGB',(cols*180,rows*150),(220,220,220))
        for i,im in enumerate(imgs): sheet.paste(im,((i%cols)*180,(i//cols)*150))
        sheet.save(out/(d.name+'.jpg'),quality=85)
print('\n'.join(str(p) for p in out.glob('*.jpg')))
