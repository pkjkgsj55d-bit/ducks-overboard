
"""Orthographic comparison of exact simulator source-part snapshots, never Roblox pixels.
Run tools/sim/run.py graphics_comparison for A and B with the same seed, then:
python art/review/render_geometry_comparison.py A.txt B.txt output.svg
"""
import sys, math, json, html
from pathlib import Path

def parse(path):
    result={}
    for line in Path(path).read_text(encoding='utf-8').splitlines():
        if line.startswith('SNAP\t'):
            _,tag,data=line.split('\t',2)
            result[tag]=json.loads(data)
    return result
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,s):return tuple(x*s for x in a)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def unit(a):
    q=math.sqrt(dot(a,a))
    return mul(a,1/q) if q>1e-9 else (0,1,0)
def avg(points):return tuple(sum(v[k] for v in points)/len(points) for k in range(3))
def polyshape(kind):
    if kind=='Ball':
        n,m=16,8
        verts=[(math.cos(2*math.pi*i/n)*math.sin(math.pi*j/m),math.cos(math.pi*j/m),math.sin(2*math.pi*i/n)*math.sin(math.pi*j/m)) for j in range(m+1) for i in range(n)]
        faces=[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m) for i in range(n)]
    elif kind=='Cylinder':
        n=20
        verts=[(x,math.cos(2*math.pi*i/n),math.sin(2*math.pi*i/n)) for x in (-1,1) for i in range(n)]
        faces=[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    elif kind=='Wedge':
        verts=[(-1,-1,-1),(1,-1,-1),(-1,-1,1),(1,-1,1),(-1,1,1),(1,1,1)]
        faces=[(0,1,3,2),(2,3,5,4),(0,2,4),(1,5,3),(0,4,5,1)]
    else:
        verts=[(x,y,z) for x in (-1,1) for y in (-1,1) for z in (-1,1)]
        faces=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    return verts,faces
SHAPES={name:polyshape(name) for name in ['Ball','Cylinder','Block','Wedge']}
def mesh(part):
    verts,faces=SHAPES.get(part['h'],SHAPES['Block'])
    p,r,s=part['p'],part['r'],part['s']
    res=[]
    for v in verts:
        x,y,z=[v[i]*s[i]*.5 for i in range(3)]
        res.append((p[0]+r[0]*x+r[1]*y+r[2]*z,p[1]+r[3]*x+r[4]*y+r[5]*z,p[2]+r[6]*x+r[7]*y+r[8]*z))
    return res,faces
def render(parts,tag,px,py,w,h):
    targets={'Harbor Egg':((8,8.5,8),(6,4,-10),42),'Rift Egg':((-8,8.5,8),(6,4,-10),42),
             'Honey Beach':((92,7,0),(18,23,-37),7.7),'Starter breaker':((0,8,-43),(17,14,-30),10)}
    origin,eye,scale=targets[tag]
    back=unit(eye); right=unit(cross((0,1,0),back)); up=unit(cross(back,right)); light=unit((-.35,.9,-.32))
    faces=[]
    for part in parts:
        verts,indices=mesh(part); middle=part['p']
        for face in indices:
            points=[verts[i] for i in face]
            center=avg(points); normal=unit(cross(sub(points[1],points[0]),sub(points[2],points[0])))
            # Correct outward direction independent of primitive winding.
            if dot(normal,sub(center,middle))<0:normal=mul(normal,-1)
            if dot(normal,back)<-.0001:continue
            shade=.56+.44*max(0,dot(normal,light))
            if part['m']=='Neon':shade=1.05
            rgb=tuple(max(0,min(255,round(v*shade*255))) for v in part['c'])
            color='#%02x%02x%02x'%rgb
            coords=[(w*.5+dot(sub(v,origin),right)*scale,h*.52-dot(sub(v,origin),up)*scale) for v in points]
            if all(v[0]<-10 or v[0]>w+10 or v[1]<-10 or v[1]>h+10 for v in coords):continue
            faces.append((dot(sub(center,origin),back),coords,color,1-part['a']))
    faces.sort(key=lambda f:f[0])
    clip='clip%d_%d'%(px,py)
    rows=['<g transform="translate(%s,%s)"><defs><clipPath id="%s"><rect width="%s" height="%s" rx="10"/></clipPath></defs><g clip-path="url(#%s)">'%(px,py,clip,w,h,clip),
          '<rect width="%s" height="%s" fill="url(#sea)"/>'%(w,h)]
    for _,pts,c,alpha in faces:
        rows.append('<polygon points="%s" fill="%s" opacity="%.2f"/>'%(' '.join('%.1f,%.1f'%p for p in pts),c,alpha))
    rows.append('</g><rect width="%s" height="%s" rx="10" fill="none" stroke="#36556d"/>'%(w,h))
    rows.append('<text x="14" y="23" font-size="12" fill="#e8f6ff">%s visible-source parts</text></g>'%len(parts))
    return ''.join(rows)

A,B=parse(sys.argv[1]),parse(sys.argv[2])
tags=['Harbor Egg','Rift Egg','Honey Beach','Starter breaker']
assert set(A)==set(B)==set(tags),(list(A),list(B))
W,H=1220,1390
out=['<svg xmlns="http://www.w3.org/2000/svg" width="%s" height="%s" viewBox="0 0 %s %s" font-family="Arial,sans-serif">'%(W,H,W,H),
     '<defs><linearGradient id="sea" x1="0" x2="0" y1="0" y2="1"><stop stop-color="#84b3cd"/><stop offset="1" stop-color="#24445c"/></linearGradient></defs>',
     '<rect width="1220" height="1390" fill="#102238"/>',
     '<text x="35" y="45" fill="#f4f9fb" font-size="27" font-weight="bold">Ducks Overboard | Graphic integration A/B</text>',
     '<text x="35" y="72" fill="#afcadd" font-size="15">Actual runtime part transforms and colors, matched cameras. Offline proxy, NOT native Studio pixels or FPS.</text>',
     '<text x="35" y="112" fill="#f6d186" font-size="19" font-weight="bold">A - Pier Adventure baseline</text>',
     '<text x="645" y="112" fill="#70e8cb" font-size="19" font-weight="bold">B - Consolidated graphics review</text>']
for i,tag in enumerate(tags):
    y=126+i*302
    out.append('<text x="35" y="%d" font-size="17" font-weight="bold" fill="#f4f9fb">%s</text>'%(y+24,html.escape(tag)))
    out.append(render(A[tag],tag,35,y+35,550,252))
    out.append(render(B[tag],tag,645,y+35,550,252))
    print(tag,len(A[tag]),len(B[tag]))
out.append('<text x="35" y="1362" fill="#afcadd" font-size="14">Shape proxy uses source CFrame / material / color / transparency; no textures, UI, dynamic shader, native lighting or particle rasterization.</text></svg>')
Path(sys.argv[3]).write_text(''.join(out),encoding='utf-8')
