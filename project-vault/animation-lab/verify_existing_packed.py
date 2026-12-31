"""Check real committed Jackal PetData bytes without replacing or writing any client source.
Stdlib-only; run python project-vault/animation-lab/verify_existing_packed.py [output-json]
"""
import re,base64,struct,math,json,hashlib,sys
from pathlib import Path
lab=Path(__file__).resolve().parent
data=lab.parents[1]/"src"/"client"/"PetData"
header=(data/"Jackal.luau").read_text(encoding="utf-8")
assert re.search(r'name="RedlineJackal",bones=24,unit=1000,',header)
clips={k:(float(t),int(n),int(o)) for k,t,n,o in re.findall(r'^\s*(Idle|Move|Hatch|Skill)=\{([\d.]+),(\d+),(\d+)\},',header,re.M)}
assert clips["Skill"]==(2.,49,216399),clips
chunks=int(re.search(r'\bchunks=(\d+)',header).group(1))
raw=base64.b64decode("".join("".join(re.findall(r'^"([A-Za-z0-9+/=]+)",\s*$',(data/f"JackalData{i}.luau").read_text(encoding="utf-8"),re.M)) for i in range(1,chunks+1)),validate=True)
offset=clips["Skill"][2]
assert len(raw)==offset+49*24*16,(len(raw),offset)
paws={i:[] for i in (11,14,17,20)}  # verified exact bone order from exporter
rows=re.findall(r'^\s*\{(\d+),"([^"]+)",\{([^}]+)\},\{([^}]+)\},(\d+),(\d+),(\d+)\},',header,re.M)
assert len(rows)==43
triangles=0
for bone,material,center,size,nv,nf,at in rows:
    bone,nv,nf,at=map(int,(bone,nv,nf,at)); triangles+=nf
    assert at+nv*11+nf*6<=clips["Idle"][2]
    if bone in paws:
        c=list(map(float,center.split(",")))
        for i in range(nv):
            vals=struct.unpack_from("<3h",raw,at+i*6)
            paws[bone].append(tuple(v/1000+x for v,x in zip(vals,c)))
assert all(paws.values())
def lerp(a,b,t):return tuple(x+(y-x)*t for x,y in zip(a,b))
def norm(q):
    v=math.sqrt(sum(x*x for x in q))
    return tuple(x/v for x in q)
def slerp(x,y,t):
    d=sum(a*b for a,b in zip(x,y))
    if d<0:y=tuple(-a for a in y);d=-d
    if d>.9995:return norm(lerp(x,y,t))
    angle=math.acos(max(-1,min(1,d)));s=math.sin(angle)
    return tuple((math.sin((1-t)*angle)*a+math.sin(t*angle)*b)/s for a,b in zip(x,y))
def key(blob,i,b):
    row=struct.unpack_from("<8h",blob,(i*24+b-1)*16)
    return tuple(v/1000 for v in row[:3]),norm(tuple(v/32767 for v in row[3:7])),row[7]/8192
def sample(blob,n,f,b):
    x=f*(n-1);i=min(int(x),n-2);u=x-i
    p,q,s=key(blob,i,b);r,h,k=key(blob,i+1,b)
    return lerp(p,r,u),slerp(q,h,u),s+(k-s)*u
def y_at(v,pose):
    p,q,s=pose;x,y,z=(a*s for a in v);qx,qy,qz,qw=q
    # y of quaternion rotation matrix times vector, then translation.
    return p[1]+2*(qx*qy+qz*qw)*x+(1-2*(qx*qx+qz*qz))*y+2*(qy*qz-qx*qw)*z
def benchmark(blob,n):
    out={}
    for b,vertices in paws.items():
        y=[]
        for i in range(121):
            T=sample(blob,n,i/120,b)
            y.append(min(y_at(v,T) for v in vertices))
        hold=sample(blob,n,.44,b)
        out[str(b)]={"minY":round(min(y),6),"maxY":round(max(y),6),"belowFloorSamples":sum(v<-.005 for v in y),"holdY":round(min(y_at(v,hold) for v in vertices),6)}
    return out
sha=lambda x:hashlib.sha256(x).hexdigest()
result={"sourceSha256":sha(raw),"prefixSha256":sha(raw[:offset]),"prefixBytes":offset,"sourceBytes":len(raw),"chunks":chunks,"pieces":len(rows),"triangles":triangles,"cases":{}}
old=raw[offset:]
result["cases"]["CURRENT-24Hz"]={"clipSha256":sha(old),"clipBytes":len(old),"samples":49,"paws":benchmark(old,49)}
for n,rate,expected in ((49,24,"99257565ebf1cd6dfcce1a4097f3c1490f06e61edb2e51756c18cbfc829728cf"),(121,60,"e34e80214d71bcf6357f656963dc771609795941b3f2a1a26395ee7a82ebfa75")):
    blob=(lab/f"RedlineJackal-B2-{rate}Hz.skill.bin").read_bytes()
    assert sha(blob)==expected and len(blob)==16*24*n
    synthetic=raw[:offset]+blob
    assert synthetic[:offset]==raw[:offset]
    result["cases"][f"B2-{rate}Hz"]={"clipSha256":sha(blob),"clipBytes":len(blob),"samples":n,"syntheticPayloadBytes":len(synthetic),"syntheticSha256":sha(synthetic),"paws":benchmark(blob,n)}
text=json.dumps(result,indent=2)
print(text)
if len(sys.argv)>1:Path(sys.argv[1]).write_text(text,encoding="utf-8")
