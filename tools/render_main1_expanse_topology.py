"""Matched actual source geometry, before/after. Not a native Studio render."""
import html, subprocess
from pathlib import Path
from world import generate
W,H=1640,1120
s=.465
centers=[415,1225]; z0=255
def rect(x,y,w,h,c,extra=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" {extra}/>'
def circ(x,y,r,c,extra=''): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}" {extra}/>'
def txt(x,y,t,size=16,c='#e8f7ff',weight='normal',anchor='middle'):
    return f'<text x="{x}" y="{y}" fill="{c}" font-family="Segoe UI,Arial,sans-serif" font-size="{size}" font-weight="{weight}" text-anchor="{anchor}">{html.escape(str(t))}</text>'
def line(x,y,x2,y2,c,w=1,extra=''): return f'<line x1="{x}" y1="{y}" x2="{x2}" y2="{y2}" stroke="{c}" stroke-width="{w}" {extra}/>'
def xy(panel,x,z): return centers[panel]+x*s,z0+z*s
data=subprocess.check_output(['luau','tools/main1_topology.luau'],text=True).splitlines()
islands=[]; bridges=[]; starts=[]; ducks=[]
for row in data:
    p=row.split('\t')
    if p[0]=='island': islands.append((int(p[1]),p[2],p[3],*map(float,p[4:])))
    elif p[0]=='bridge': bridges.append((int(p[1]),p[2],*map(float,p[3:])))
    elif p[0]=='starter': starts.append((int(p[1]),p[2],p[3],*map(float,p[4:])))
    elif p[0]=='duck': ducks.append((p[1],int(p[2]),*map(float,p[3:])))
assert len(islands)==13 and len(ducks)==702 and len(starts)==8
out=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">',rect(0,0,W,H,'#081b2a'),
     txt(W/2,40,'DUCKS OVERBOARD  /  MAIN 1 RESCUE EXPANSE',30,weight='bold'),
     txt(W/2,67,'Matched source-derived walkable geometry   •   Same 0.465 pixels per stud on both panels   •   Not a Studio screenshot',15,'#aaccdc')]
world=generate()
colors={'RescueStation':'#2ba79b','Poppy':'#e38378','Honey':'#e3b75d','Lilac':'#b19be8','Bluebell':'#499ed1','MainSpawnHub':'#68c9be','StarterRescueExpanse':'#87d3a0'}
for panel,title in enumerate(('BEFORE  /  GRAND HARBOR','AFTER  /  16 NEW RESCUE DISTRICTS')):
    left=15+panel*810
    out.extend([rect(left,90,800,960,'#0e3047','rx="14" stroke="#355b70"'),
        txt(centers[panel],118,title,22,weight='bold'),
        txt(centers[panel],140,'78 duck sites  •  109,765 sq studs' if panel==0 else '702 duck sites  •  978,648 sq studs',16,'#c0ffcf','bold')])
    for z in range(0,1701,200):
        gx,gy=xy(panel,0,z);out.append(line(left+12,gy,left+788,gy,'#1e4860',.8,'stroke-dasharray="3 5"'))
        if z%400==0: out.append(txt(left+9,gy-5,z,10,'#7399ad',anchor='start'))
    # Real static deck part shapes. Old panel omits only newly added groups.
    for gname,g in world.items():
        if gname not in colors or (panel==0 and gname=='StarterRescueExpanse'):continue
        for name,obj in g.items():
            if not isinstance(obj,dict) or '$properties' not in obj:continue
            p=obj['$properties']
            if not p['CanCollide']:continue
            x,y,z,*r=p['CFrame']; sx,sy,sz=p['Size']; gx,gz=xy(panel,x,z)
            c=colors[gname]
            if gname=='StarterRescueExpanse':c='#8fd5bf' if x<0 else '#e9c26a'
            if p.get('Shape')=='Cylinder':
                out.append(circ(gx,gz,sy*s/2,c,'stroke="#d9f3ed" stroke-width=".7"'))
            else:
                ww=(abs(r[0])*sx+abs(r[2])*sz)*s;dd=(abs(r[6])*sx+abs(r[8])*sz)*s
                out.append(rect(gx-ww/2,gz-dd/2,ww,dd,c,'stroke="#d9f3ed" stroke-width=".6"'))
    # Runtime linked deck and Outer policy circles/bridges (server build uses
    # these exact arrays; the actual assembled supports are in strict tests).
    gx,gz=xy(panel,0,143)
    out.append(rect(gx-8*s,gz-37*s,16*s,74*s,'#e9c285'))
    gx,gz=xy(panel,0,150);out.append(circ(gx,gz,22*s,'#e9c285'))
    for i,_,x,z,w,d in bridges:
        if panel==0 and i>4:continue
        gx,gz=xy(panel,x,z);out.append(rect(gx-w*s/2,gz-d*s/2,w*s,d*s,'#e9c285','stroke="#f8db92" stroke-width=".7"'))
    for i,_,title,x,z,r in islands:
        if panel==0 and i>5:continue
        gx,gz=xy(panel,x,z)
        c='#9dd4b2' if i<=5 else ('#86d7be' if x<0 else '#e9c26a')
        out.append(circ(gx,gz,r*s,c,'stroke="#d7f7e7" stroke-width="1"'))
        if i==1 or i>5:
            out.append(circ(gx,gz,18*s,'#147d82','stroke="#ffe286" stroke-width="1.8"'))
        out.append(txt(gx,gz-12,'Exchange' if i==1 else title,10 if i<=5 else 12,'#152f39','bold'))
        if i>5:out.append(txt(gx,gz+20,'31 duck sites  •  local bank',11,'#173842'))
    if panel==1:
        for i,_,title,x,z,w,d in starts:
            gx,gz=xy(panel,x,z);out.append(circ(gx,gz,18*s,'#168989','stroke="#ffe286" stroke-width="1"'))
    for name,i,x,z in ducks:
        if panel==0 and ((name=='starter' and i>47) or (name=='outer' and i>31)):continue
        gx,gz=xy(panel,x,z);out.append(circ(gx,gz,1.15,'#fff9b8','stroke="#544525" stroke-width=".4"'))
    # Authentic origin / main portals / egg pavilions.
    gx,gz=xy(panel,0,-192);out.append(circ(gx,gz,4.6,'#ffffff','stroke="#123442" stroke-width="1.6"'))
    out.append(txt(gx+28,gz+23,'GRAND SPAWN',11,'#e9f9ff','bold','start'))
    gx,gz=xy(panel,106,-192);out.append(txt(gx+16,gz,'EGGS',11,'#fbe2a7','bold','start'))
    gx,gz=xy(panel,-106,-192);out.append(txt(gx-16,gz,'MAPS',11,'#e8d7ff','bold','end'))
    gx,gz=xy(panel,0,0);out.append(circ(gx,gz,18*s,'#147d82','stroke="#f7dd75" stroke-width="1.6"'))
    if panel==1:
        gx,gz=xy(panel,-320,-110);out.append(txt(gx,gz-12,'8 NEW STARTER BANKS',12,'#d5f7e2','bold'))
        gx,gz=xy(panel,0,1500);out.append(txt(gx,gz,'All eight Outer satellites',15,'#b5d6e4','bold'))
        out.append(txt(gx,gz+20,'connected by real wide bridges',13,'#b5d6e4'))
        gx,gz=xy(panel,0,1650);out.append(txt(gx,gz,'Same gates and old giant-wave challenge',12,'#b5d6e4'))
    else:
        gx,gz=xy(panel,0,1200)
        out.append(txt(gx,gz,'Original Main 1 occupies just the upper footprint.',18,'#a5c5d8','bold'))
        out.append(txt(gx,gz+28,'Both panels retain the same scale and origin.',14,'#a5c5d8'))
out.extend([txt(W/2,1082,'8.916× measured dry rescue area  •  3.016× Outer width  •  Original Grand Spawn, docks, eggs, gates and later maps remain',17,'#c2ffdc','bold'),
    txt(W/2,1105,'Yellow dots = actual physical duck sites   /   dark teal circles = real local bank rings   /   tan strips = walkable connectors',13,'#9bbdd0'),'</svg>'])
Path('art/review').mkdir(parents=True,exist_ok=True)
Path('art/review/Main1RescueExpanseTopology.svg').write_text('\n'.join(out),encoding='utf-8')
