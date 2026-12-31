"""Offline Redline Jackal skill prototype. No Roblox runtime changes or asset uploads.
Run: blender -b -t 4 --python motion_lab.py -- <output-dir>
Uses the unchanged original art/blender/build_pets.py in this checkout.
"""
import bpy, math, sys, json, time
from pathlib import Path
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parents[2] / 'art' / 'blender'))
import build_pets as B
out=Path(sys.argv[sys.argv.index("--")+1]); out.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
p=B.jackal()
scene=bpy.context.scene
scene.render.fps=30
base=bpy.data.actions["RedlineJackal_Skill"]
def span(t,a,b): return B.span(t,a,b)
def bump(t,a,b,c): return B.bump(t,a,b,c)
def new(t,put):
    # Slow readable anticipation, no attacks while holding normalized .44.
    ready=span(t,.04,.32)*(1-span(t,.46,.51))
    thrust=bump(t,.46,.54,.65)
    recoil=bump(t,.54,.62,.76)
    land=bump(t,.68,.78,.92)
    echo=sum(bump(t,a,a+.035,a+.09)*k for a,k in ((.64,.38),(.77,.20)))
    put("Root",loc=(0,.42*thrust,-.10*ready+.21*thrust-.09*land))
    put("Hips", rot=(7*ready-5*thrust+3*land,0,0))
    put("Chest", rot=(-9*ready+12*thrust-5*recoil,0,0))
    put("Neck",rot=(14*ready-18*thrust+6*recoil,0,0))
    put("Head",rot=(-7*ready+24*thrust-9*recoil+8*echo,0,5*echo))
    put("Jaw",rot=(-3-5*ready-32*thrust-9*echo,0,0))
    for k in "LR":
        put("Ear"+k,rot=(-22*ready-10*thrust+12*recoil,0,(3 if k=="L" else -3)*ready))
    for i in range(1,5):
        lag=.014*i
        q=bump(t,.48+lag,.55+lag,.72+lag)
        carry=bump(t,.57+lag,.67+lag,.85+lag)
        put("Tail"+str(i),rot=(-5*ready+8*q-5*carry,0,(-1)**i*(12*q-6*carry)))
    for f in "FB":
        for k in "LR":
            push=thrust*(.95 if f=="B" else -.55)
            put(f+k+"1",rot=(-5*ready+16*push-6*land,0,0))
            put(f+k+"2",rot=((1 if f=="B" else -1)*(10*ready-13*push+10*land),0,0))
            put(f+k+"3",rot=(5*ready-12*push-8*land,0,0))
alt=p.clip("Skill_PolishLab",2,new,{"Anticipation":.04,"Hold":.44,"Impact":.54,"Recovery":.78},step=1)
# Iteration 2 starts with a lower center of mass and exaggerated forward head/neck snap.
def grounded(t,put):
    new(t,put)
    ready=span(t,.04,.32)*(1-span(t,.46,.52))
    thrust=bump(t,.46,.54,.66)
    land=bump(t,.68,.78,.92)
    recoil=bump(t,.54,.64,.76)
    put("Root",loc=(0,.52*thrust-.12*ready,-.22*ready-.24*thrust-.12*land))
    put("Chest",rot=(-12*ready+13*thrust-5*recoil,0,0))
    put("Neck",rot=(17*ready-28*thrust+6*recoil,0,0))
    put("Head",rot=(-10*ready+35*thrust-12*recoil,0,0))
    put("Jaw",rot=(-3-3*ready-46*thrust,0,0))
seed=p.clip("Skill_GroundedSeed",2,grounded,step=1)
rig=p.rig
def choose(a):
    rig.animation_data.action=a
    if hasattr(a,"slots") and a.slots: rig.animation_data.action_slot=a.slots[0]
# Explicit world-space ankle targets: planted hind paws, planted front-right,
# front-left briefly lifted forward for a single readable swipe.
def solve(tag, t):
    upper, lower, paw=(rig.pose.bones[tag+str(i)] for i in (1,2,3))
    ankle = paw.bone.head_local.copy()
    # Rest paw toes extend slightly below z=0; lift the target by their measured rest mesh extent.
    ankle.z+=.018 if tag[0]=="B" else .008
    if tag=="FL":
        q=bump(t,.46,.55,.68)
        ankle.y+=.25*q
        ankle.z+=.34*q
    hip=upper.head.copy()
    a,b=upper.bone.length,lower.bone.length
    r=ankle-hip; distance=r.length
    direction=r.normalized()
    d=min(a+b-.0001,max(abs(a-b)+.0001,distance))
    target=hip+direction*d
    bend=lower.bone.head_local-upper.bone.head_local
    bend-=direction*bend.dot(direction)
    if bend.length<1e-6: bend=direction.orthogonal()
    bend.normalize()
    along=(a*a-b*b+d*d)/(2*d)
    knee=hip+direction*along+bend*math.sqrt(max(0,a*a-along*along))
    def orient(pb, endpoint):
        m=pb.matrix.copy()
        current=(pb.tail-pb.head).normalized()
        dest=(endpoint-pb.head).normalized()
        q=current.rotation_difference(dest)
        m2=(q.to_matrix() @ m.to_3x3()).to_4x4()
        m2.translation=pb.head
        pb.matrix=m2
        bpy.context.view_layer.update()
    orient(upper,knee);orient(lower,target)
    m=paw.bone.matrix_local.copy()
    m.translation=paw.head
    paw.matrix=m
    bpy.context.view_layer.update()
    return (paw.head-ankle).length
# Bake to a distinct Action, no special constraints needed in runtime.
rows=[]; max_error=0
choose(seed)
for i in range(121):
    f=1+i/2
    scene.frame_set(int(f),subframe=f-int(f))
    for tag in ("FL","FR","BL","BR"):
        max_error=max(max_error,solve(tag,i/120))
    row={}
    for b in rig.pose.bones:
        rot=b.rotation_euler.copy()
        if rows: rot.make_compatible(rows[-1][b.name][1])
        row[b.name]=(b.location.copy(),rot,b.scale.copy())
    rows.append(row)
better=bpy.data.actions.new("RedlineJackal_Skill_GroundedLab")
better.use_fake_user=True;choose(better)
for i,row in enumerate(rows):
    f=1+i/2
    for bone in rig.pose.bones:
        bone.location,bone.rotation_euler,bone.scale=row[bone.name]
        for prop in ("location","rotation_euler","scale"):bone.keyframe_insert(prop,frame=f)
# Linear interpolation between every authored frame avoids Euler Bézier overshoot.
if hasattr(better,"fcurves"):
    for fc in better.fcurves:
        for key in fc.keyframe_points: key.interpolation="LINEAR"
for label,t in (("Anticipation",.04),("Hold",.44),("Impact",.54),("Recovery",.78)):
    better.pose_markers.new(label).frame=1+round(t*60)
print("IK maximum ankle target error",max_error,flush=True)
# identical camera, lighting, material and geometry for all A/B frames.
cam=B.stage((0,0,2.4),13.5)
cam.data.type='ORTHO'; cam.data.ortho_scale=8.8
cam.location=(11,4,6.0); cam.rotation_euler=(Vector((0,0,2.1))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine="BLENDER_WORKBENCH"
scene.display.shading.light="STUDIO"
scene.display.shading.studio_light="paint.sl"
scene.display.shading.color_type="MATERIAL"
scene.display.shading.show_shadows=True
scene.display.shading.show_cavity=True
scene.display.shading.cavity_type="BOTH"
scene.display.shading.background_type="WORLD"
scene.world.color=(.12,.14,.18)
scene.render.resolution_x=640; scene.render.resolution_y=400
scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
scene.view_settings.view_transform="Standard"
def assign(a):
    p.rig.animation_data.action=a
    if hasattr(a,"slots") and a.slots: p.rig.animation_data.action_slot=a.slots[0]
def obs():
    return {b.name: [round(x,4) for x in b.matrix.translation] for b in p.rig.pose.bones}
metrics={"ik_max_ankle_target_error":max_error,"triangles":sum(len(m.data.polygons) for m in p.meshes),"meshes":len(p.meshes),"bones":len(p.bones),"frames":{}}
for label,a in (("A",base),("B",alt),("C",better)):
    assign(a)
    for t in (.04,.28,.44,.54,.78,.98):
        f=1+60*t;scene.frame_set(int(f),subframe=f-int(f))
        metrics["frames"][f"{label}-{t:.2f}"]=obs()
        scene.render.filepath=str(out/f"{label}-{t:.2f}.png")
        started=time.monotonic()
        bpy.ops.render.render(write_still=True)
        print(label,t,"render_s",round(time.monotonic()-started,2),flush=True)
assign(better)
scene.frame_set(1); scene.frame_end=61
bpy.ops.wm.save_as_mainfile(filepath=str(out/"RedlineJackal-MotionLab.blend"),compress=True)
(out/"metrics.json").write_text(json.dumps(metrics,indent=2))
print("PROTOTYPE COMPLETE",metrics["triangles"],metrics["meshes"],metrics["bones"])
