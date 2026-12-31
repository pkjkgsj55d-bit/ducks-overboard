from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
import sys
p=Path(sys.argv[1])
im=Image.new('RGB',(1464,1360),(12,17,27));d=ImageDraw.Draw(im)
font='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
f=ImageFont.truetype(font,24); small=ImageFont.truetype(font,16)
d.text((14,8),'REDLINE JACKAL / MOTION LAB - same rig, camera and duration (2 sec)',font=f,fill='#E3D6C0')
for j,txt in enumerate(('A   /  Original skill','B1   /  Timing-only trial','B2   /  Final contact bake')):
 d.text((10+j*488,44),txt,font=f,fill=['#C2CEDD','#E7B981','#9CDED0'][j])
for i,t in enumerate(('.28','.44','.54','.78')):
    y=78+i*320
    for j,letter in enumerate(('A','B','C')):
      img=Image.open(p/f'{letter}-0{t}.png').convert('RGB').resize((480,300),Image.Resampling.LANCZOS)
      im.paste(img,(4+j*488,y))
    d.text((10,y+300),f'{float(t)*2:.2f}s  /  '+('coil','hold point','primary impact','recovery')[i],font=small,fill='#E3D6C0')
im.save(p/'MotionLab-Final.jpg',quality=88)
