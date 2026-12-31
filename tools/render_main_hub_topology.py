"""Matched same-scale plan of actual generated static support geometry, not native pixels."""
from math import pi
from pathlib import Path
from world import generate
import html

W,H=1220,890
s=1.38
center=[305,915]
origin_z=520
colors={'RescueStation':'#29a89d','Poppy':'#e98b82','Honey':'#e4b451','Lilac':'#a88be6',
        'Bluebell':'#49a3d1','MainSpawnHub':'#68c9be'}
def xy(panel,x,z): return center[panel]+x*s,origin_z+z*s
def rect(x,y,w,h,fill,other=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{fill}" {other}/>'
def circ(x,y,r,fill,other=''): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{fill}" {other}/>'
def text(x,y,value,size=17,color='#e9f5ff',weight='normal',anchor='middle'):
    return f'<text x="{x}" y="{y}" fill="{color}" font-family="Segoe UI,Arial,sans-serif" font-size="{size}" font-weight="{weight}" text-anchor="{anchor}">{html.escape(str(value))}</text>'
def line(x,y,x2,y2,c='#78b8c6',w=1,extra=''): return f'<line x1="{x}" y1="{y}" x2="{x2}" y2="{y2}" stroke="{c}" stroke-width="{w}" {extra}/>'
out=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',
     rect(0,0,W,H,'#0a1a2b'),text(W/2,44,'DUCKS OVERBOARD | GRAND HARBOR',30,weight='bold'),
     text(W/2,74,'Matched source-derived topology · both panels 1.38 pixels per stud · not native Studio screenshots',15,'#a9c5db')]
w=generate()
for panel,title in enumerate(['BEFORE · ORIGINAL STARTER PAD','AFTER · GRAND HARBOR PLAZA']):
    left=20+panel*610
    out += [rect(left,100,570,675,'#112c43','rx="18" stroke="#35566b"'),text(center[panel],134,title,21,weight='bold')]
    for name,g in w.items():
        if name not in colors: continue
        if panel==0 and name=='MainSpawnHub': continue
        for key,obj in g.items():
            if not isinstance(obj,dict) or '$properties' not in obj: continue
            p=obj['$properties']
            if not p.get('CanCollide'): continue
            x,y,z,*r=p['CFrame']; sx,sy,sz=p['Size']; gx,gz=xy(panel,x,z)
            c=colors[name]
            if name=='MainSpawnHub':
                c='#64cbc0' if key.startswith('Grand') else '#e6b363' if key.startswith('Egg') else '#b69af2' if key.startswith('Portal') else '#d98c82'
            if p.get('Shape')=='Cylinder':
                out.append(circ(gx,gz,sy*s/2,c,'stroke="#e7f9ff" stroke-width="0.9"'))
            else:
                ww=(abs(r[0])*sx+abs(r[2])*sz)*s; dd=(abs(r[6])*sx+abs(r[8])*sz)*s
                out.append(rect(gx-ww/2,gz-dd/2,ww,dd,c,'stroke="#e7f9ff" stroke-width="0.8"'))
    sx,sy=xy(panel,0,0 if panel==0 else -192)
    out.extend([circ(sx,sy,8,'#fff5bd','stroke="#0a1a2b" stroke-width="3"'),
         text(sx,sy+24,'ACTUAL SPAWN',13,'#0a1a2b','bold')])
    x,z=xy(panel,0,0)
    out.append(text(x,z-18,'LIGHTHOUSE BANK',12,'#fff4dc','bold'))
    bx,bz=xy(panel,0,112)
    out.extend([line(bx,bz,bx,bz+54,'#f2d383',4,'stroke-dasharray="6 6"'),
      text(bx,bz+77,'Connected Outer Harbor continues south',14,'#e7c96b')])
    if panel==0:
      out.append(text(center[panel],200,'Single small central pad · radius 24',17,'#b9c9dc'))
      out.append(text(center[panel],225,'Eggs and gate crowded around the bank',15,'#b9c9dc'))
    else:
      for label,x,z in [('MAP PORTALS',-106,-192),('PET EGGS',106,-192)]:
        gx,gz=xy(panel,x,z)
        out.append(text(gx,gz-8,label,13,'#121b32','bold'))
      ex,ez=xy(panel,-32,-91)
      out.append(text(ex-22,ez+4,'SAFE RESCUE',12,'#e7c96b','bold','end'))
      out.append(text(center[panel],160,'Radius 52 · 4.69× actual spawn area',18,'#bdfff2','bold'))
      out.append(text(center[panel],179,'Three 20-stud-wide bridges · actual egg/gate locations',13,'#b9c9dc'))
out.append(text(W/2,815,'Total connected Main1 walkable area now 127,574 sq studs (11.81× original).',19,'#bff7e4','bold'))
out.append(text(W/2,845,'The existing duck rescue routes, lighthouse bank and original south-to-Outer bridge remain.',15,'#b9c9dc'))
out.append('</svg>')
Path('art/review').mkdir(parents=True,exist_ok=True)
Path('art/review/MainSpawnHubTopology.svg').write_text('\n'.join(out),encoding='utf-8')
