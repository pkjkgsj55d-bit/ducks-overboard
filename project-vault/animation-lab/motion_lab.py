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
metrics={"triangles":sum(len(m.data.polygons) for m in p.meshes),"meshes":len(p.meshes),"bones":len(p.bones),"frames":{}}
for label,a in (("A",base),("B",alt)):
    assign(a)
    for t in (.04,.28,.44,.54,.78,.98):
        f=1+60*t;scene.frame_set(int(f),subframe=f-int(f))
        metrics["frames"][f"{label}-{t:.2f}"]=obs()
        scene.render.filepath=str(out/f"{label}-{t:.2f}.png")
        started=time.monotonic()
        bpy.ops.render.render(write_still=True)
        print(label,t,"render_s",round(time.monotonic()-started,2),flush=True)
assign(alt)
scene.frame_set(1); scene.frame_end=61
bpy.ops.wm.save_as_mainfile(filepath=str(out/"RedlineJackal-MotionLab.blend"),compress=True)
(out/"metrics.json").write_text(json.dumps(metrics,indent=2))
print("PROTOTYPE COMPLETE",metrics["triangles"],metrics["meshes"],metrics["bones"])
