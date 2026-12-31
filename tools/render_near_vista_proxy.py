"""Source-generated same-camera arrival A/B. Software projection of actual authored
static primitives and actual site markers, not Roblox renderer/native FPS evidence.
Usage: py -3 tools/render_near_vista_proxy.py --baseline build/base66ff
"""
import argparse, math, html, runpy, subprocess
from pathlib import Path
from world import generate
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def sub(a,b):return tuple(x-y for x,y in zip(a,b))
def mul(a,s):return tuple(x*s for x in a)
def dot(a,b):return sum(x*y for x,y in zip(a,b))
def cross(a,b):return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(a):return mul(a,1/max(1e-10,math.sqrt(dot(a,a))))
def mesh(shape,size):
    x,y,z=(v/2 for v in size)
    if shape=='Cylinder':
        n=16
        v=[(side*x,y*math.cos(i*2*math.pi/n),z*math.sin(i*2*math.pi/n)) for side in (-1,1) for i in range(n)]
        f=[tuple(range(n-1,-1,-1)),tuple(range(n,n*2))]
        f += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
        return v,f
    if shape=='Ball':
        n,m=12,8;v=[]
        for j in range(m+1):
            p=math.pi*j/m
            for i in range(n):
                a=2*math.pi*i/n;v.append((x*math.sin(p)*math.cos(a),y*math.cos(p),z*math.sin(p)*math.sin(a)))
        return v,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m) for i in range(n)]
    if shape=='WedgePart':
        v=[(-x,-y,-z),(x,-y,-z),(-x,-y,z),(x,-y,z),(-x,y,z),(x,y,z)]
        return v,[(0,1,3,2),(2,3,5,4),(0,4,5,1),(0,2,4),(1,5,3)]
    v=[(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),(-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
    f=[(0,3,2,1),(4,5,6,7),(0,4,7,3),(1,2,6,5),(0,1,5,4)]
    # Local top quads stop entire long boardwalks from being sorted as a
    # single average-depth polygon behind closer elevated surfaces.
    nx=max(1,math.ceil(size[0]/14));nz=max(1,math.ceil(size[2]/14))
    for i in range(nx):
        for j in range(nz):
            a,b=-x+2*x*i/nx,-x+2*x*(i+1)/nx
            c,d=-z+2*z*j/nz,-z+2*z*(j+1)/nz
            k=len(v);v.extend([(a,y,c),(b,y,c),(b,y,d),(a,y,d)]);f.append((k,k+1,k+2,k+3))
    return v,f
def parts(node):
    if isinstance(node,dict) and node.get('$className') in ('Part','WedgePart','SpawnLocation'):
        yield node
    if isinstance(node,dict):
        for k,v in node.items():
            if not k.startswith('$'):yield from parts(v)
def site_rows(root):
    result=subprocess.check_output(['luau','tools/main1_topology.luau'],cwd=str(root),text=True)
    return [(float(q[3]),float(q[4])) for q in (line.split('\t') for line in result.splitlines()) if q[:2]==['duck','starter']]
def face_clip(poly,zmin=.25):
    out=[]
    for a,b in zip(poly,poly[1:]+poly[:1]):
        ai,bi=a[2]>=zmin,b[2]>=zmin
        if ai:out.append(a)
        if ai!=bi:
            t=(zmin-a[2])/(b[2]-a[2]);out.append(add(a,mul(sub(b,a),t)))
    return out
def panel(world,sites,origin,target,bit,label,W=940,H=510):
    fw=norm(sub(target,origin));right=norm(cross((0,1,0),fw));up=cross(fw,right);f=H/2/math.tan(math.radians(70)/2)
    def camera(v):
        p=sub(v,origin);return dot(p,right),dot(p,up),dot(p,fw)
    def project(p):return W/2+f*p[0]/p[2],H/2-f*p[1]/p[2]
    faces=[]
    def addpart(obj):
        p=obj['$properties'];x,y,z,*r=p['CFrame'];size=p['Size']
        if p['Transparency']>=.98 or max(size)>1000:return
        # Limit to genuine local foreground/midground; no invented distant scene.
        if math.hypot(x-origin[0],z-origin[2])>440+max(size)/2:return
        shape='WedgePart' if obj.get('$className')=='WedgePart' else p.get('Shape','Block')
        vv,ff=mesh(shape,size);at=(x,y,z)
        v=[add(at,tuple(sum(r[i*3+j]*q[j] for j in range(3)) for i in range(3))) for q in vv]
        cam=[camera(q) for q in v]
        for idx in ff:
            q=[cam[i] for i in idx]
            if all(a[2]<.25 for a in q):continue
            clipped=face_clip(q)
            if len(clipped)<3:continue
            xy=[project(a) for a in clipped]
            if max(a[0] for a in xy)<0 or min(a[0] for a in xy)>W or max(a[1] for a in xy)<0 or min(a[1] for a in xy)>H:continue
            n=norm(cross(sub(v[idx[1]],v[idx[0]]),sub(v[idx[2]],v[idx[0]])))
            shade=.77+.23*abs(dot(n,norm((-.4,.8,-.5))))
            color=tuple(max(0,min(255,round(c*255*shade))) for c in p['Color'])
            col='#%02x%02x%02x'%color
            dep=sum(a[2] for a in clipped)/len(clipped)
            faces.append((dep,'poly',xy,col,p['Transparency']))
        paint=obj.get('Paint',{}).get('Word',{}).get('$properties',{})
        label=paint.get('Text')
        if label:
            # Roblox plaque is a real SurfaceGui on local -Z. Text here is a
            # projected readability proxy, not exact native GUI rasterization.
            front=(-r[2],-r[5],-r[8])
            if dot(front,sub(origin,at))>0:
                center=add(at,mul(front,size[2]/2+.025));cp=camera(center)
                if cp[2]>.25:
                    xx,yy=project(cp);w=f*size[0]/cp[2];h=f*size[1]/cp[2]
                    fs=min(h*.65,w/max(1,len(label)*.58))
                    if fs>=3 and -w<xx<W+w and -h<yy<H+h:
                        faces.append((cp[2]-.1,'text',(xx,yy,fs,label),'#fff4df',0))
    for obj in parts(world):addpart(obj)
    # Same representational gold markers for both actual catalogs.
    for x,z in sites:
        if math.hypot(x-origin[0],z-origin[2])>350:continue
        p={'$properties':{'CFrame':[x,6.7,z,1,0,0,0,1,0,0,0,1],'Size':[1.7,1.4,1.7],
            'Shape':'Ball','Transparency':0,'Color':[1,.81,.23]}}
        addpart(p)
    # Horizon is an analytical sea backdrop, not misleading synthetic terrain.
    horizon=H/2+f*dot((0,1,0),fw)/max(.001,dot((0,1,0),up))
    horizon=max(0,min(H,horizon))
    out=[f'<g clip-path="url(#clip{bit})">',f'<rect width="{W}" height="{H}" fill="#bdeaff"/>',
         f'<rect y="{horizon}" width="{W}" height="{H-horizon}" fill="#39bccc"/>']
    for dep,kind,xy,col,alpha in sorted(faces,key=lambda o:o[0],reverse=True):
        if kind=='text':
            x,y,fs,sign_label=xy;out.append(f'<text x="{x:.1f}" y="{y+fs*.3:.1f}" fill="{col}" font-family="Segoe UI,Arial" font-weight="bold" font-size="{fs:.1f}" text-anchor="middle">{html.escape(sign_label)}</text>')
        else:
            points=' '.join(f'{x:.1f},{y:.1f}' for x,y in xy)
            out.append(f'<polygon points="{points}" fill="{col}" fill-opacity="{1-alpha:.3f}"/>')
    out.append(f'<rect x="10" y="10" width="390" height="32" rx="8" fill="#102d41" fill-opacity=".86"/><text x="23" y="31" fill="#fff" font-size="15" font-family="Segoe UI,Arial">{html.escape(label)}</text>')
    out.append('</g>')
    return '\n'.join(out)
def main():
    a=argparse.ArgumentParser();a.add_argument('--baseline',type=Path,required=True);args=a.parse_args()
    base=runpy.run_path(str(args.baseline/'tools/world.py'))['generate']()
    new=generate();oldsites=site_rows(args.baseline);newsites=site_rows(Path('.'))
    assert len(oldsites)==len(newsites)==423
    W,H=1940,1725
    out=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><rect width="{W}" height="{H}" fill="#0c1e30"/>',
         '<text x="970" y="35" font-family="Segoe UI,Arial" font-size="27" fill="#eefcff" text-anchor="middle" font-weight="bold">BEFORE / AFTER   •   ACTUAL FIRST-RESCUE VISTA</text>',
         '<text x="970" y="60" fill="#a9d3e7" font-family="Segoe UI,Arial" font-size="15" text-anchor="middle">Matched 70° perspective primitive projection, identical camera positions and angles; source geometry proxy, not native Roblox Studio</text>',
        '<defs>'+''.join(f'<clipPath id="clip{i}"><rect width="940" height="510" rx="12"/></clipPath>' for i in range(6))+'</defs>']
    views=[((0,16,-214),(0,13,-192),'At actual spawn / forward rescue-facing'),
           ((0,18,-185),(0,14,-145),'30 studs forward / actual shared deck'),
           ((100,16,-167),(100,13,-145),'First new coast entry / matched world pose')]
    for row,(origin,target,label) in enumerate(views):
        for col,(world,sites) in enumerate(((base,oldsites),(new,newsites))):
            bit=row*2+col;x=20+col*960;y=80+row*535
            out.append(f'<g transform="translate({x},{y})">')
            out.append(panel(world,sites,origin,target,bit,('BEFORE' if col==0 else 'AFTER')+' / '+label))
            out.append('</g>')
    out.append('<text x="970" y="1710" fill="#b8f8d5" font-family="Segoe UI,Arial" font-size="16" text-anchor="middle">Golden markers are authored pickup centers; real boardwalk, coasts and skyline primitives only. Native lighting, textures, avatars and dynamic terrain are not simulated.</text></svg>')
    Path('art/review').mkdir(exist_ok=True,parents=True)
    Path('art/review/NearRescueVistaProxy.svg').write_text('\n'.join(out),encoding='utf-8')
if __name__=='__main__':main()
