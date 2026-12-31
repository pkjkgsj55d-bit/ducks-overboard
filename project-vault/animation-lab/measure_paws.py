"""Measure rendered-world paw mesh penetration and three planted paws across 60 Hz samples."""
import bpy,math,json,sys
from pathlib import Path
scene=bpy.context.scene;rig=bpy.data.objects["RedlineJackal"]
paw_names=("FL3","FR3","BL3","BR3")
meshes=[o for o in rig.children if o.type=="MESH"]
ids={}
for o in meshes:
    mapping={g.index:g.name for g in o.vertex_groups}
    for name in paw_names:
        ids[(o.name,name)]=[v.index for v in o.data.vertices if any(mapping[g.group]==name and g.weight>.95 for g in v.groups)]
result={}
for label,action in (("A","RedlineJackal_Skill"),("B1","RedlineJackal_Skill_PolishLab"),("B2","RedlineJackal_Skill_GroundedLab")):
    a=bpy.data.actions[action]
    rig.animation_data.action=a
    if hasattr(a,'slots') and a.slots: rig.animation_data.action_slot=a.slots[0]
    minima={name:[] for name in paw_names}
    anchors={name:[] for name in paw_names}
    for i in range(121):
        f=1+i/2; scene.frame_set(int(f),subframe=f-int(f))
        dg=bpy.context.evaluated_depsgraph_get()
        points={name:[] for name in paw_names}
        for o in meshes:
            ev=o.evaluated_get(dg); me=ev.to_mesh()
            for name in paw_names:
                points[name].extend(ev.matrix_world@me.vertices[k].co for k in ids[(o.name,name)])
            ev.to_mesh_clear()
        for name in paw_names:
            minima[name].append(min(v.z for v in points[name]))
            anchors[name].append(rig.pose.bones[name].head.copy())
    result[label]={name:{"minZ":round(min(minima[name]),5),"maxZ":round(max(minima[name]),5),"belowFloorFrames":sum(z<-.005 for z in minima[name]),"stanceAnchorDrift":round(max((v-anchors[name][0]).length for i,v in enumerate(anchors[name]) if not (label=="B2" and name=="FL3" and .46<=i/120<=.68)),5)} for name in paw_names}
path=Path(sys.argv[sys.argv.index("--")+1])
path.write_text(json.dumps(result,indent=2))
print(json.dumps(result,indent=2))
