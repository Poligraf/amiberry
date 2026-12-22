import sys,glob
from PIL import Image
rows=sys.argv[2:]; W,H=150,100
im=Image.new('RGB',(W*10,H*len(rows)),'white')
for r,g in enumerate(rows):
    for c,f in enumerate(sorted(glob.glob(f'shots-{g}/*.png'))[:10]):
        try: x=Image.open(f).convert('RGB').resize((W-2,H-2)); im.paste(x,(c*W,r*H))
        except Exception: pass
im.save(sys.argv[1])
