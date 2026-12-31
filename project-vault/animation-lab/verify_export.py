"""Validate existing packed-track export at 24/60Hz without modifying game assets.
Run blender -b <isolated MotionLab.blend> --python verify_export.py -- <output_dir>
Blender 4.3 compatibility: exporter Action.slots guard only; preserve tracks() math.
"""
import bpy,struct,math,json,hashlib,sys,importlib.util,types
from pathlib import Path
from mathutils import Vector, Quaternion
output=Path(sys.argv[sys.argv.index("--")+1]);output.mkdir(parents=True,exist_ok=True)
# Import exact exporter source with only Blender <4.4's absent Action.slots guard.
local=Path(__file__).resolve().parent
repo_exporter=local.parents[1]/"art"/"blender"/"export_runtime.py"
source=repo_exporter if repo_exporter.exists() else local/"export_runtime.py"
sys.path.insert(0,str(source.parent))
exporter=types.ModuleType("motion_lab_export_runtime")
exporter.__file__=str(source)
code=source.read_text(encoding="utf-8")
code=code.replace("if act.slots:", "if hasattr(act, 'slots') and act.slots:")
exec(compile(code,str(source),"exec"),exporter.__dict__)
E=exporter
rig=bpy.data.objects["RedlineJackal"];scene=bpy.context.scene
mesh=[o for o in rig.children if o.type=="MESH"]
pet=types.SimpleNamespace(name="RedlineJackal",rig=rig,meshes=mesh,mats={"Obsidian":("221E2A",.6,.24,0,1),"Armor":("3A3440",.8,.3,0,1),"Red":("FF1228",0,.2,2.4,1)})
bones=[b.name for b in rig.data.bones]; boneIndex={b:i for i,b in enumerate(bones)}
scale=E.SIZE["jackal"]
parts=E.pieces(pet,scale)
# Geometry is exact packed positions (relative coords quantized by millistud) plus 4-decimal center from existing generator.
paw_names=("FL3","FR3","BL3","BR3")
paw_verts={k:[] for k in paw_names}
joint_coords={}
for part in parts:
    center=part["center"]
    c=Vector(tuple(round(v,4) for v in center))
    bone=part["bone"]
    for v in part["pos"]:
        original=center+v
        packed_v=c+Vector(tuple(round(x*E.UNIT)/E.UNIT for x in v))
        if bone in paw_names: paw_verts[bone].append(packed_v)
        key=(part["mat"],tuple(round(x,6) for x in original))
        joint_coords.setdefault(key,{})[bone]=packed_v
seams=[x for x in joint_coords.values() if len(x)>1]
base=bpy.data.actions["RedlineJackal_Skill"]
better=bpy.data.actions["RedlineJackal_Skill_GroundedLab"]
assert len(bones)==24
def outpack(action, rate):
    original_name=base.name
    other_name=better.name
    if action==better:
        base.name="RedlineJackal_Skill_OriginalTemp"
        better.name=original_name
    try:
        E.RATE={"Skill":rate}
        name,duration,n,data=E.tracks(pet,bones,scale)[0]
        packed=b"".join(struct.pack("<8h",*row) for row in data)
        assert len(packed)==16*n*len(bones)
        return packed,duration,n
    finally:
        if action==better:
            better.name=other_name
            base.name=original_name
def sample(blob,n,fraction,bi):
    x=max(0,min(1,fraction))*(n-1); f=min(int(x),n-2);u=x-f
    def decode(i):
        row=struct.unpack_from("<8h",blob,(i*len(bones)+bi)*16)
        p=Vector(tuple(v/E.UNIT for v in row[:3]))
        q=Quaternion((row[6]/32767,row[3]/32767,row[4]/32767,row[5]/32767)).normalized()
        s=row[7]/8192
        return p,q,s
    p,q,s=decode(f);r,h,k=decode(f+1)
    return p.lerp(r,u),q.slerp(h,u),s+(k-s)*u
def transformed(v,t):
    p,q,s=t
    return p+q@(v*s)
results={"bones":len(bones),"boneOrder":bones,"pieces":len(parts),"triangles":sum(len(p["faces"]) for p in parts),"uniqueCrossBoneCoords":len(seams),"thresholdStuds":-.005,"cases":{}}
for label,action in (("A",base),("B2",better)):
    for rate in (24,60):
        blob,duration,n=outpack(action,rate)
        fn=f"RedlineJackal-{label}-{rate}Hz.skill.bin"
        (output/fn).write_bytes(blob)
        mins={k:[] for k in paw_names}; maxjoint=0.; sumjoint=0.; count=0
        hold={}
        for i in range(122):
            fraction=i/120 if i<=120 else .44
            transforms={b:sample(blob,n,fraction,bi) for b,bi in boneIndex.items()}
            for b in paw_names:
                y=min(transformed(v,transforms[b]).y for v in paw_verts[b])
                # Last sample is exact live .44 hold, not included in 121 sample benchmark.
                if i<121: mins[b].append(y)
                else: hold[b]=round(y,6)
            if i<121:
                for seam in seams:
                    ps=[transformed(v,transforms[b]) for b,v in seam.items()]
                    for j,a in enumerate(ps):
                        for b in ps[j+1:]:
                            distance=(a-b).length
                            maxjoint=max(maxjoint,distance)
                            sumjoint+=distance;count+=1
        results["cases"][f"{label}-{rate}Hz"]={"clip":"Skill","seconds":duration,"samples":n,"packedBytes":len(blob),"sha256":hashlib.sha256(blob).hexdigest(),"file":fn,"paws":{b:{"minY":round(min(v),6),"maxY":round(max(v),6),"belowFloorSamples":sum(y<-.005 for y in v)} for b,v in mins.items()},"holdFraction":.44,"holdPawMinY":hold,"sharedJointCoordinateMaxSeparation":round(maxjoint,6),"sharedJointCoordinateMeanSeparation":round(sumjoint/max(1,count),6)}
        print(label,rate,json.dumps(results["cases"][f"{label}-{rate}Hz"]),flush=True)
(output/"export-contact-metrics.json").write_text(json.dumps(results,indent=2))
print("PACKED EXPORT COMPLETE",json.dumps({k:v for k,v in results.items() if k!="cases"}),flush=True)
