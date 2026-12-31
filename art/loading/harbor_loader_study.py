"""Original low-poly harbor loader art study; Blender headless only, never runtime.
Usage: blender -b --python harbor_loader_study.py -- /path/study.png [/path/study.blend]
"""
import bpy
import math
import random
import sys
from pathlib import Path
from mathutils import Vector

args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
output=Path(args[0] if args else "harbor-loader-study.png").resolve()
output.parent.mkdir(parents=True,exist_ok=True)
if len(args)>1: blend=Path(args[1]).resolve()
else: blend=output.with_suffix(".blend")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
rng=random.Random(47)

def mat(name,rgb,rough=.5,metal=0,emission=0):
    m=bpy.data.materials.new(name); m.use_nodes=True
    p=m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value=(*rgb,1)
    p.inputs["Roughness"].default_value=rough
    p.inputs["Metallic"].default_value=metal
    if emission:
        p.inputs["Emission Color"].default_value=(*rgb,1)
        p.inputs["Emission Strength"].default_value=emission
    return m

navy=mat("Midnight navy",(.016,.058,.10),.28,.12)
sea=mat("Deep teal",(.028,.25,.30),.32,.12)
teal=mat("Sea glass",(.06,.56,.52),.25,.18)
foam=mat("Sea foam",(.58,.9,.78),.48,0,.12)
warm=mat("Sunset amber",(.98,.56,.15),.36,0,.15)
beak=mat("Duck beak",(.93,.25,.055),.43)
ivory=mat("Warm ivory",(.92,.79,.52),.44)
red=mat("Brick red",(.47,.11,.12),.38)
dark=mat("Harbor iron",(.035,.05,.075),.32,.25)
wood=[mat("Dock plank "+str(i),(.28+i*.026,.14+i*.016,.083+i*.01),.73) for i in range(4)]
purple=mat("Violet companion",(.39,.22,.72),.24,.23)
crystal=mat("Sea glass companion",(.09,.65,.58),.18,.21)
light=mat("Warm lamp",(.99,.65,.22),.18,0,3)
sun=mat("Sun relief",(.99,.37,.08),.5,0,1.7)

def assign(obj,material):
    obj.data.materials.append(material)
    return obj

def cube(name,loc,size,material,bevel=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    o=bpy.context.object; o.name=name; o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    assign(o,material)
    if bevel:
        mod=o.modifiers.new("Soft cut","BEVEL"); mod.width=bevel; mod.segments=1
    return o

def cylinder(name,loc,r1,r2,depth,material,vertices=12):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices,radius1=r1,radius2=r2,depth=depth,location=loc)
    o=bpy.context.object; o.name=name; return assign(o,material)

def ico(name,loc,scale,material,sub=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub,radius=1,location=loc)
    o=bpy.context.object; o.name=name; o.scale=scale; return assign(o,material)

def line(name,points,radius,material):
    c=bpy.data.curves.new(name,'CURVE'); c.dimensions='3D'; c.bevel_depth=radius;c.bevel_resolution=1
    s=c.splines.new('POLY'); s.points.add(len(points)-1)
    for p,xyz in zip(s.points,points): p.co=(*xyz,1)
    o=bpy.data.objects.new(name,c); bpy.context.collection.objects.link(o); return assign(o,material)

# Blank left water intentionally leaves room for native title.
cube("Ocean plane",(0,0,-.25),(46,46,.1),navy)
for i in range(42):
    x,y=rng.uniform(-11,15),rng.uniform(-8,10)
    o=cube("Sea relief",(x,y,-.17),(rng.uniform(.55,2.3),.045,.035),sea if i%4 else teal)
    o.rotation_euler[2]=rng.uniform(-.19,.19)
# Right-hand rescue dock and pilings.
for j in range(14):
    y=-3.5+j*.43
    cube("Original plank",(6.4,y,.28),(6.6,.40,.27),wood[j%4],.025)
for x in (3.3,9.4):
    for y in (-3.4,-.5,2.1):
        cylinder("Dock piling",(x,y,-.15),.11,.12,1.05,dark,8)
for x in (3.25,9.55):
    cube("Dock border",(x,-.7,.45),(.14,6.1,.16),dark,.022)
# Lighthouse silhouette, taper and alternating bands.
tx,ty=8.0,1.15
cylinder("Lighthouse plinth",(tx,ty,.64),1.0,.83,.38,dark)
for j in range(5):
    r=.75-j*.065
    cylinder("Lighthouse stripe",(tx,ty,1.0+j*.49),r,r-.065,.50,ivory if j%2==0 else red)
cylinder("Balcony",(tx,ty,3.45),.79,.79,.17,dark)
cylinder("Lamp",(tx,ty,3.78),.48,.48,.55,light,10)
for j in range(6):
    a=j*math.tau/6
    cylinder("Lamp pillar",(tx+.49*math.cos(a),ty+.49*math.sin(a),3.78),.035,.035,.61,dark,6)
cylinder("Roof",(tx,ty,4.23),.7,.05,.46,dark)
ico("Finial",(tx,ty,4.52),(.08,.08,.12),warm,1)
cube("Shutter",(tx,ty-.68,1.9),(.26,.11,.44),dark,.03)
# Original duck; friendly silhouette and facets.
ico("Duck body",(4.65,-2.45,.93),(.77,.51,.51),warm)
ico("Duck head",(5.13,-2.47,1.51),(.40,.39,.42),ivory)
ico("Duck beak",(5.43,-2.79,1.42),(.25,.18,.12),beak,1)
for y in (-2.78,-2.20):
    ico("Duck eye",(5.20,y,1.62),(.057,.057,.057),dark,1)
ico("Duck wing",(4.5,-2.91,.99),(.43,.13,.24),ivory,1)
# Geometric companions.
for name,loc,main,accent in [("Sea-glass", (3.60,-1.25,.95),crystal,foam),("Violet",(6.15,-1.65,1.1),purple,ivory)]:
    ico(name+" core",loc,(.39,.31,.49),main,1)
    ico(name+" top",(loc[0],loc[1],loc[2]+.39),(.19,.17,.29),accent,1)
    for sign in (-1,1):
        o=ico(name+" fin",(loc[0]+sign*.35,loc[1],loc[2]+.02),(.10,.29,.33),main,1)
        o.rotation_euler[1]=sign*.52
# Distant wave/portal silhouette, all original curves.
pts=[]
for i in range(23):
    a=(-.25+i*.080)*math.pi
    pts.append((8.9+2.9*math.cos(a),5.6,2.5+2.35*math.sin(a)))
line("Curling swell",pts,.22,teal)
line("Foam edge",[(x,y-.17,z+.15) for x,y,z in pts],.055,foam)
ico("Sun disc",(10.0,6.8,4.95),(1.24,.40,1.24),sun,3)
# Camera and low-cost studio lighting.
def point(obj,target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(11,-20,13))
cam=bpy.context.object; point(cam,(2.6,.8,1.45)); cam.data.type='ORTHO'; cam.data.ortho_scale=23.5
bpy.context.scene.camera=cam
for name,loc,target,power,size,col in [
    ("Warm sunset key",(3,-5,10),(5,0,1),1800,9,(1,.66,.36)),
    ("Cool water fill",(-5,-1,7),(4,0,1),1050,8,(.38,.78,1)),
    ("Rim",(10,8,9),(5,0,2),1300,7,(1,.71,.39))]:
    bpy.ops.object.light_add(type='AREA',location=loc)
    a=bpy.context.object; a.name=name; a.data.energy=power; a.data.shape='DISK'; a.data.size=size; a.data.color=col; point(a,target)
scene=bpy.context.scene
scene.render.engine='CYCLES'; scene.cycles.device='CPU'; scene.cycles.samples=32
scene.cycles.use_denoising=False  # works on CPU builds without OpenImageDenoise
scene.world.color=(.19,.22,.30)
scene.render.resolution_x=960; scene.render.resolution_y=540; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(output)
scene.view_settings.view_transform='AgX'
bpy.ops.wm.save_as_mainfile(filepath=str(blend))
bpy.ops.render.render(write_still=True)
print("HARBOR_STUDY_RENDERED",output)
