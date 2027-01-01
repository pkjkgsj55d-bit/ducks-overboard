"""Exact generated Grand Plaza gallery footprint/obstacle audit; no native claim."""
import math, re
from pathlib import Path
from world import generate

ROOT=Path(__file__).resolve().parents[1]
s=(ROOT/"src/shared/PetGallery.luau").read_text()
constant=lambda key:float(re.search(rf"{key}=([0-9.]+)",s).group(1))
r=constant("PlinthRadius");floor=constant("Floor");height=constant("Height")
pet_radius=constant("PetRadius");pet_height=constant("PetHeight")
angles=[int(x) for x in re.search(r"ipairs\(\{([-0-9,]+)\}\)",s).group(1).split(",")]
orbit=float(re.search(r"x=([0-9.]+)\*math.sin",s).group(1))
centers=[(orbit*math.sin(math.radians(a)),-192-orbit*math.cos(math.radians(a))) for a in angles]
tree=generate()
def parts(node):
    for n,ch in node.items():
        if n.startswith("$") or not isinstance(ch,dict):continue
        if ch.get("$className") in ("Part","WedgePart","SpawnLocation"):yield n,ch["$properties"]
        elif ch.get("$className")=="Model":yield from parts(ch)
def bounds(p):
    x,y,z,*rot=p["CFrame"];size=p["Size"]
    e=[sum(abs(rot[i*3+j])*size[j]/2 for j in range(3)) for i in range(3)]
    return (x-e[0],x+e[0],y-e[1],y+e[1],z-e[2],z+e[2])
all_parts=list(parts(tree))
plaza=next(p for n,p in all_parts if n.startswith("GrandWalkable"))
x,y,z,*rot=plaza["CFrame"];size=plaza["Size"]
assert plaza["CanCollide"] and plaza["CanQuery"] and plaza["Anchored"]
def supported(px,pz):
    # Actual authored cylinder at its upper face, local X cylinder axis.
    dx,dy,dz=px-x,6-y,pz-z
    q=[rot[i]*dx+rot[3+i]*dy+rot[6+i]*dz for i in range(3)]
    return abs(q[0])<=size[0]/2+1e-6 and (q[1]/(size[1]/2))**2+(q[2]/(size[2]/2))**2<=1+1e-6
minimum=(1e6,"")
obstacles=[]
for n,p in all_parts:
    if p.get("Transparency",0)>=.98:continue
    a,b,c,d,e,f=bounds(p)
    if d<=floor+.001 or c>=floor+height+pet_height+2:continue
    if b<-65 or a>65 or f<-255 or e>-180:continue
    obstacles.append((n,p,(a,b,c,d,e,f)))
for i,(sx,sz) in enumerate(centers,1):
    for k in range(32):
        a=k*math.pi/16
        assert supported(sx+r*math.cos(a),sz+r*math.sin(a)),f"stand {i} unsupported actual footprint"
    for name,p,(a,b,c,d,e,f) in obstacles:
        dx=max(a-sx,0,sx-b);dz=max(e-sz,0,sz-f)
        clearance=math.hypot(dx,dz)-r
        if clearance<minimum[0]:minimum=(clearance,f"{i}:{name}")
        assert clearance>=0, f"stand {i} overlaps actual {name} by {-clearance}"
assert pet_radius<r and len(centers)==6
print(f"PASS six gallery footprints on exact generated cylinder; minimum nonfloor art clearance {minimum[0]:.3f} studs ({minimum[1]})")

# Optional top-down source-derived review. It is a geometry diagram, not native pixels.
if "--svg" in __import__("sys").argv:
    scale=5;ox=420;oz=192
    def pt(x,z):return ox+x*scale,380+(z+oz)*scale
    def circle(x,z,r,fill,stroke="none",width=1):
        q,w=pt(x,z);return f'<circle cx="{q:.1f}" cy="{w:.1f}" r="{r*scale:.1f}" fill="{fill}" stroke="{stroke}" stroke-width="{width}"/>'
    def line(a,b,color,width,dash=""):
        x,y=pt(*a);u,v=pt(*b)
        return f'<line x1="{x:.1f}" y1="{y:.1f}" x2="{u:.1f}" y2="{v:.1f}" stroke="{color}" stroke-width="{width}" stroke-dasharray="{dash}" stroke-linecap="round"/>'
    rows=['<svg xmlns="http://www.w3.org/2000/svg" width="840" height="685" viewBox="0 0 840 685" font-family="Arial,sans-serif">',
          '<rect width="840" height="685" fill="#12283a"/>',
          '<text x="24" y="34" font-size="25" font-weight="bold" fill="#fff4d7">Grand Plaza | Companion Gallery</text>',
          '<text x="24" y="58" font-size="14" fill="#b1c7c9">Exact source-plan placement; not native engine pixels. Six noncolliding stands behind spawn.</text>']
    rows += [circle(0,-192,52,"#23bdb1","#d3f2e6",2),circle(0,-192,50,"#b5e3d3"),circle(0,-192,47.6,"#65d6ca")]
    # Source actual raised obstacles only, as conservative horizontal outlines.
    for n,p,(a,b,c,d,e,f) in obstacles:
        x,y=pt(a,e);u,v=pt(b,f)
        rgb=tuple(round(k*255) for k in p.get("Color",[.6,.6,.6]));color="#%02x%02x%02x"%rgb
        rows.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{u-x:.1f}" height="{v-y:.1f}" rx="2" fill="{color}" fill-opacity=".88" stroke="#17384b" stroke-width="1"/>')
    # Existing distinct functional routes from the central spawn, not altered.
    rows += [line((0,-192),(52,-192),"#f4d97a",10,"12 7"),line((0,-192),(-52,-192),"#a89ef2",10,"12 7"),
             line((0,-192),(0,-164),"#ffe2a6",10,"12 7"),circle(0,-192,5,"#f8f5e6","#1c5968",2)]
    for i,(sx,sz) in enumerate(centers,1):
        rows += [circle(sx,sz,r,"#fff1d6","#17384b",1.7),circle(sx,sz,3.325,"#ffd36a"),circle(sx,sz,3.075,"#167e84"),circle(sx,sz,pet_radius,"none","#fff4d7",1)]
        x,y=pt(sx,sz);rows.append(f'<text x="{x:.1f}" y="{y+5:.1f}" fill="#fff4d7" font-size="15" font-weight="bold" text-anchor="middle">{i}</text>')
    rows += ['<text x="420" y="391" font-size="13" fill="#17384b" text-anchor="middle">SPAWN</text>',
             '<text x="673" y="397" font-size="13" fill="#fff4d7">EGGS</text>',
             '<text x="90" y="397" font-size="13" fill="#fff4d7">PORTALS</text>',
             '<text x="420" y="544" font-size="13" fill="#17384b" text-anchor="middle">RESCUE VISTA</text>',
             '<rect x="24" y="599" width="792" height="65" rx="12" fill="#0d1e2b" stroke="#36586a"/>',
             '<text x="42" y="625" font-size="15" fill="#f6d186">1: Your companion. 2-6: other currently equipped companions.</text>',
             f'<text x="42" y="646" font-size="14" fill="#b1c7c9">Pedestal radius {r:.2f}; pose radius up to {pet_radius:.2f}. Closest nonfloor art {minimum[0]:.3f} studs clear.</text></svg>']
    out=ROOT/"art/review/PetGalleryPlacement.svg";out.write_text("".join(rows),encoding="utf-8")
