"""Project actual sampled static and local visual parts, same camera each pair.
Generate rows using tools/sim/later_world_visual.luau on baseline and candidate.
No native material, Lighting, avatars, bloom, texture or physics claim.
"""
import argparse, html, math
from pathlib import Path
from render_near_vista_proxy import panel

def load(path):
    data=Path(path).read_bytes()
    txt=data.decode('utf-16') if data[:2] in (b'\xff\xfe',b'\xfe\xff') else data.decode('utf-8')
    groups={}
    support=[]
    for line in txt.splitlines():
        t=line.split('\t')
        if t[0]=='SUPPORT':support.append(line)
        if t[0]!='ART':continue
        zone,name,shape=t[1:4]
        nums=list(map(float,t[4:]))
        p={'$className':'Part','$properties':{'Transparency':nums[0],'Color':nums[1:4],
            'Size':nums[4:7],'CFrame':nums[7:],'Shape':shape}}
        w=groups.setdefault(zone,{})
        if name=="Sea surface": w["sea_color"] = "#%02x%02x%02x" % tuple(round(v*255) for v in nums[1:4]);continue
        w[str(len(w))]=p
    return groups,sorted(support)

def main():
    a=argparse.ArgumentParser()
    a.add_argument('--before',default='build/later-world-before.txt')
    a.add_argument('--after',default='build/later-world-after.txt')
    a.add_argument('--out',default='art/review/LaterWorldArrivalProxy.svg')
    p=a.parse_args();before,old=load(p.before);after,new=load(p.after)
    assert old==new and len(old)==24
    out=['<svg xmlns="http://www.w3.org/2000/svg" width="1940" height="1725" viewBox="0 0 1940 1725"><rect width="1940" height="1725" fill="#0c1e30"/>',
         '<text x="970" y="35" font-family="Segoe UI,Arial" font-size="27" fill="#eefcff" text-anchor="middle" font-weight="bold">LATER WORLDS / ACTUAL ARRIVAL GEOMETRY A/B</text>',
         '<text x="970" y="60" fill="#a9d3e7" font-family="Segoe UI,Arial" font-size="15" text-anchor="middle">Matched 70-degree view toward offshore landmark from actual arrival; real part transforms, source projection only (not native Roblox)</text>',
         '<defs>'+''.join(f'<clipPath id="clip{i}"><rect width="940" height="510" rx="12"/></clipPath>' for i in range(6))+'</defs>']
    for row,(zone,x,z,side) in enumerate((('stormglass',1680,1200,1),('embervault',4800,1200,1),('aurora',7900,1200,-1))):
        # Player at genuine arrival; camera behind 17 studs with slight downwards pitch.
        origin=(x-side*12,15,z+12);target=(x+side*35,10,z-35)
        for col,w in enumerate((before,after)):
            i=row*2+col
            out.append(f'<g transform="translate({20+960*col},{80+535*row})">')
            out.append(panel(w[zone],[],origin,target,i,('BEFORE' if col==0 else 'AFTER')+' / '+zone.title()).replace('#39bccc',w[zone]['sea_color']))
            out.append('</g>')
    out.append('<text x="970" y="1710" fill="#b8f8d5" font-family="Segoe UI,Arial" font-size="16" text-anchor="middle">Same 24 actual support transform rows; new offshore cosmetic parts only. Lighting, texture and native motion require Play test.</text></svg>')
    path=Path(p.out);path.parent.mkdir(exist_ok=True,parents=True);path.write_text('\n'.join(out),encoding='utf-8')
if __name__=='__main__':main()