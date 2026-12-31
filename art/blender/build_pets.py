"""Build the four chase pets as rigged, animated Blender creatures.

    pip install bpy        # Blender 5.x as a Python module, Python 3.13
    python art/blender/build_pets.py OUT_DIR [--render] [--only moth]

Everything is authored here, no downloaded assets. Creatures face +Y so the glTF
front lands on Roblox -Z. One skinned mesh per material, because a Roblox MeshPart
has one surface. Units are studs.
"""
import math, random, sys
from pathlib import Path
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

V = Vector
TAU = math.tau
FPS = 30


def rgb(h):
    def lin(c): return c/12.92 if c <= .04045 else ((c+.055)/1.055)**2.4
    return tuple(lin(int(h[i:i+2], 16)/255) for i in (0, 2, 4)) + (1,)


# material: (rings, sides) multipliers for organic tubes
DETAIL = {"Hide": (1.9, 1.6), "Obsidian": (2.2, 1.5), "Velvet": (1.7, 1.3), "Cable": (1.6, 1.2)}


def scales(i, j, n, s, a):
    """Overlapping diamond scales, smoother along the belly."""
    belly = max(0, -math.sin(a))
    return 1+(.045 if (i+j) % 2 else -.02)*(1-.75*belly)+.03*belly*(1 if i % 3 == 0 else 0)


def muscle(i, j, n, s, a):
    """Long tendons and tight cuts, like stretched black glass."""
    return 1+.045*math.sin(a*4+s*9)+.03*math.sin(a*7-s*17)+(.02 if (i+j) % 2 else 0)*abs(math.cos(a))


def fur(i, j, n, s, a): return 1+(.07 if (i*3+j) % 3 == 0 else 0)
def ribbed(i, j, n, s, a): return 1+(.10 if i % 2 else -.05)


RELIEF = {"Hide": scales, "Obsidian": muscle, "Velvet": fur, "Cable": ribbed}


class Pet:
    """Collects geometry per material, then skins it to one armature."""
    def __init__(self, name, mats):
        self.name, self.mats, self.geo, self.bones = name, mats, {m: [] for m in mats}, []

    def bone(self, name, head, tail, parent=None):
        self.bones.append((name, V(head), V(tail), parent))
        return name

    def add(self, mat, verts, faces, weights, smooth=True):
        """weights: bone name for a rigid piece, or one {bone: weight} per vertex."""
        self.geo[mat].append(([V(v) for v in verts], faces, weights, smooth))

    # Shapes ---------------------------------------------------------------
    def loft(self, mat, pts, radii, chain, sides=12, up=(0, 0, 1), box=1.0, smooth=True, power=1.0):
        """Tube through pts. radii are (width, height). box > 1 squares the section."""
        pts = [V(p) for p in pts]
        radii = [r if isinstance(r, tuple) else (r, r) for r in radii]
        dense = smooth and sides >= 8 and mat in DETAIL
        if dense:       # finer rings and sides, so relief and highlights stay crisp up close
            up_n = max(len(pts), min(110, round(len(pts)*DETAIL[mat][0])))
            rr = catmull([(a, b, 0) for a, b in radii], up_n)
            pts, radii, sides = catmull(pts, up_n), [(max(r.x, .004), max(r.y, .004)) for r in rr], round(sides*DETAIL[mat][1])
        verts, faces, weights = [], [], []
        for i, p in enumerate(pts):
            t = (pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized()
            side = t.cross(V(up))
            side = side.normalized() if side.length > 1e-4 else V((1, 0, 0))
            top = side.cross(t)
            rx, rz = radii[i] if isinstance(radii[i], tuple) else (radii[i], radii[i])
            for j in range(sides):
                a = TAU*j/sides
                c, s = math.cos(a), math.sin(a)
                k = lambda q: math.copysign(abs(q)**(1/box), q)
                f = RELIEF[mat](i, j, sides, i/(len(pts)-1), a) if dense else 1
                verts.append(p+side*rx*k(c)*f+top*rz*k(s)*f)
                weights.append(chain if isinstance(chain, str) else self.blend(chain, (i/(len(pts)-1))**power))
        n = len(pts)
        for i in range(n-1):
            for j in range(sides):
                a, b = i*sides+j, i*sides+(j+1) % sides
                faces.append((a, b, b+sides, a+sides))
        faces.append(tuple(reversed(range(sides))))
        faces.append(tuple(range((n-1)*sides, n*sides)))
        self.add(mat, verts, faces, weights if not isinstance(chain, str) else chain, smooth)

    @staticmethod
    def blend(chain, s):
        x = s*len(chain)-.5
        i = math.floor(x)
        f = x-i
        a, b = max(0, min(len(chain)-1, i)), max(0, min(len(chain)-1, i+1))
        return {chain[a]: 1.0} if a == b else {chain[a]: 1-f, chain[b]: f}

    def blade(self, mat, base, tip, width, thick, flat, bone, belly=.35, curve=(0, 0, 0)):
        """Faceted shard with a raised spine. flat is the direction of the wide edge."""
        base, tip, flat = V(base), V(tip), V(flat)
        ax = (tip-base).normalized()
        flat = (flat-ax*flat.dot(ax)).normalized()
        nor = ax.cross(flat)
        mid = base.lerp(tip, belly)+V(curve)
        def section(c, w, h):   # edge, bevel, spine, bevel, edge and the same below
            return [c-flat*w, c-flat*w*.72+nor*h*.42, c+nor*h, c+flat*w*.72+nor*h*.42,
                    c+flat*w, c+flat*w*.72-nor*h*.42, c-nor*h, c-flat*w*.72-nor*h*.42]
        near = mid.lerp(tip, .55)
        v = section(base, width*.45, thick*.7)+section(mid, width, thick)+section(near, width*.52, thick*.55)+[tip]
        f = [tuple(reversed(range(8)))]
        for r in (0, 8): f += [(r+j, r+(j+1) % 8, r+8+(j+1) % 8, r+8+j) for j in range(8)]
        f += [(16+j, 16+(j+1) % 8, 24) for j in range(8)]
        self.add(mat, v, f, bone, False)

    def gem(self, mat, c, r, bone, seg=8, rings=5, stretch=(1, 1, 1), smooth=False):
        c = V(c)
        v = [c+V((0, 0, r*stretch[2]))]
        for i in range(1, rings):
            p = math.pi*i/rings
            for j in range(seg):
                a = TAU*(j+.5*(i % 2))/seg
                v.append(c+V((r*math.sin(p)*math.cos(a)*stretch[0], r*math.sin(p)*math.sin(a)*stretch[1], r*math.cos(p)*stretch[2])))
        v.append(c-V((0, 0, r*stretch[2])))
        f = [(0, 1+j, 1+(j+1) % seg) for j in range(seg)]
        for i in range(rings-2):
            for j in range(seg):
                a, b = 1+i*seg+j, 1+i*seg+(j+1) % seg
                f.append((a, a+seg, b+seg, b))
        e, o = len(v)-1, 1+(rings-2)*seg
        f += [(e, o+(j+1) % seg, o+j) for j in range(seg)]
        self.add(mat, v, f, bone, smooth)

    def ring(self, mat, c, r, w, bone, normal=(0, 0, 1), seg=32, start=0, arc=TAU, tube=4):
        q = V((0, 0, 1)).rotation_difference(V(normal))
        n = seg if arc >= TAU-1e-6 else seg+1
        v, f = [], []
        for i in range(n):
            a = start+arc*i/seg
            for j in range(tube):
                b = TAU*j/tube
                rr = r+w*math.cos(b)
                v.append(V(c)+q @ V((rr*math.cos(a), rr*math.sin(a), w*math.sin(b))))
        for i in range(seg):
            for j in range(tube):
                a, b = i*tube+j, i*tube+(j+1) % tube
                k = ((i+1) % n)*tube
                f.append((a, k+j, k+(j+1) % tube, b))
        self.add(mat, v, f, bone)

    # Assembly --------------------------------------------------------------
    def build(self):
        arm = bpy.data.armatures.new(self.name+"_Rig")
        rig = bpy.data.objects.new(self.name, arm)
        bpy.context.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode='EDIT')
        for n, h, t, p in self.bones:
            b = arm.edit_bones.new(n)
            b.head, b.tail = h, t
            if p: b.parent = arm.edit_bones[p]
        bpy.ops.object.mode_set(mode='OBJECT')
        for b in rig.pose.bones: b.rotation_mode = 'XYZ'
        names = {b[0] for b in self.bones}
        self.meshes = []
        for mat, parts in self.geo.items():
            if not parts: continue
            verts, faces, groups, smooth = [], [], {}, []
            for vs, fs, w, sm in parts:
                o = len(verts)
                verts += vs
                faces += [tuple(o+i for i in f) for f in fs]
                smooth += [sm]*len(fs)
                for i in range(len(vs)):
                    for bone, x in ({w: 1.0} if isinstance(w, str) else w[i]).items():
                        assert bone in names, bone
                        groups.setdefault(bone, []).append((o+i, x))
            me = bpy.data.meshes.new(f"{self.name}_{mat}")
            me.from_pydata(verts, [], faces)
            me.polygons.foreach_set("use_smooth", smooth)
            ob = bpy.data.objects.new(me.name, me)
            bpy.context.collection.objects.link(ob)
            me.materials.append(material(self.name, mat, self.mats[mat]))
            for bone, items in groups.items():
                g = ob.vertex_groups.new(name=bone)
                for i, x in items: g.add([i], x, 'REPLACE')
            bpy.ops.object.select_all(action='DESELECT')
            ob.select_set(True)
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.mode_set(mode='EDIT')
            bpy.ops.mesh.select_all(action='SELECT')
            bpy.ops.mesh.normals_make_consistent(inside=False)
            bpy.ops.mesh.quads_convert_to_tris()
            bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.01)
            bpy.ops.object.mode_set(mode='OBJECT')
            me.set_sharp_from_angle(angle=math.radians(38))
            ob.parent = rig
            ob.modifiers.new("Rig", 'ARMATURE').object = rig
            self.meshes.append(ob)
        self.rig = rig
        return self

    def clip(self, name, seconds, pose, marks=None, step=2):
        """pose(t 0..1, set) where set(bone, rot=degrees xyz, loc, scale)."""
        rig = self.rig
        rig.animation_data_create()
        act = bpy.data.actions.new(f"{self.name}_{name}")
        act.use_fake_user = True
        rig.animation_data.action = act
        last = round(seconds*FPS)
        for f in list(range(0, last, step))+[last]:
            state = {}
            def put(bone, rot=(0, 0, 0), loc=(0, 0, 0), scale=1):
                state[bone] = (rot, loc, scale)
            pose(f/last, put)
            for b in rig.pose.bones:
                rot, loc, sc = state.get(b.name, ((0, 0, 0), (0, 0, 0), 1))
                b.rotation_euler = [math.radians(r) for r in rot]
                b.location = loc
                b.scale = (sc, sc, sc) if isinstance(sc, (int, float)) else sc
                for path in ("rotation_euler", "location", "scale"):
                    b.keyframe_insert(path, frame=f+1)
        for label, t in (marks or {}).items():
            act.pose_markers.new(label).frame = 1+round(t*last)
        return act


def material(pet, key, spec):
    m = bpy.data.materials.new(f"{pet}_{key}")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    color, metal, rough, glow, alpha = spec
    b.inputs["Base Color"].default_value = rgb(color)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if glow:
        b.inputs["Emission Color"].default_value = rgb(color)
        b.inputs["Emission Strength"].default_value = glow
    b.inputs["Alpha"].default_value = alpha
    m.diffuse_color = rgb(color)
    return m


def wave(t, speed=1, phase=0): return math.sin(TAU*(t*speed+phase))
def ease(t): t = max(0, min(1, t)); return t*t*(3-2*t)
def span(t, a, b): return ease((t-a)/(b-a))
def bump(t, a, b, c): return span(t, a, b)*(1-span(t, b, c))


def catmull(p, n):
    p = [V(x) for x in p]
    out = []
    for i in range(n):
        x = i/(n-1)*(len(p)-1)
        k = min(int(x), len(p)-2)
        u = x-k
        a, b, c, d = p[max(k-1, 0)], p[k], p[k+1], p[min(k+2, len(p)-1)]
        out.append(.5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(3*b-a-3*c+d)*u**3))
    return out


# --------------------------------------------------------------------------
def leviathan():
    """Heavy coiled serpent, a collapsed star held between its jaws."""
    p = Pet("GravestarLeviathan", {
        "Hide": ("121B3F", .35, .38, 0, 1), "Plate": ("2B3F86", .75, .28, 0, 1),
        "Bone": ("C9D6F2", .1, .42, 0, 1), "Star": ("4E9BFF", 0, .3, 3, 1), "Core": ("FFF3D6", 0, .3, 14, 1)})
    path = catmull([(0, -3.3, .35), (1.25, -2.9, .45), (1.75, -1.7, .55), (.75, -.75, .7), (-.95, -.75, .95),
                    (-1.55, .2, 1.35), (-.85, 1.1, 2.1), (.05, 1.15, 2.95), (.1, 1.45, 3.55)], 46)
    N, chain = 10, []
    p.bone("Root", (0, 0, 0), (0, .6, 0))
    prev = "Root"
    for i in range(N):
        a, b = path[round(i*45/N)], path[round((i+1)*45/N)]
        prev = p.bone(f"Spine{i+1:02}", a, b, prev)
        chain.append(prev)
    rad = []
    for i in range(46):
        s = i/45
        r = .06+.62*math.sin(math.pi*min(1, s*.62+.02))**.9
        rad.append((r*1.0, r*.92))
    p.loft("Hide", path, rad, chain, sides=14)
    for i in range(3, 43):
        s = i/45
        t = (path[i+1]-path[i-1]).normalized()
        side = t.cross(V((0, 0, 1))).normalized()
        top = side.cross(t)
        w = p.blend(chain, s)
        bone = max(w, key=w.get)
        r = rad[i][0]
        if i % 2:   # overlapping back plates and a crest that grows toward the neck
            h = r*(.75+.75*s)
            p.blade("Plate", path[i]+top*r*.72, path[i]+top*(r+h)-t*h*.85, r*.36, r*.16, t, bone)
            for sg in (-1, 1):
                d = (side*sg*.85+top*.5).normalized()
                p.blade("Plate", path[i]+d*r*.82+t*r*.3, path[i]+d*r*1.3-t*r*1.1, r*.42, r*.12, top, bone)
        else:       # starlight leaking between the plates
            for sg in (-1, 1):
                d = (side*sg+top*.02).normalized()
                p.gem("Star", path[i]+d*r*.97, r*.12, bone, 6, 4, (1, 1, .7))
    tail = path[0]
    for a in (-38, 0, 38):
        d = Matrix.Rotation(math.radians(a), 3, 'Z') @ V((-.95, -.35, .12))
        p.blade("Plate", tail+V((.12, 0, 0)), tail+d*1.15, .2, .05, (0, 0, 1), chain[0])
    # Head: wedge skull, split jaw, swept horns.
    h = path[-1]
    head = p.bone("Head", h, h+V((0, 1.1, 0)), prev)
    jaw = p.bone("Jaw", h+V((0, .25, -.28)), h+V((0, 1.5, -.75)), head)
    star = p.bone("Star", h+V((0, 1.5, -.12)), h+V((0, 1.5, .4)), head)
    p.loft("Hide", [h+V((0, y, z)) for y, z in ((-.35, -.05), (.1, .08), (.55, .16), (1.0, .2), (1.5, .24), (1.85, .22))],
           [(.42, .4), (.66, .46), (.62, .4), (.44, .27), (.32, .19), (.16, .1)], head, 12, box=1.35)
    p.loft("Hide", [h+V((0, y, z)) for y, z in ((.05, -.3), (.5, -.46), (1.0, -.62), (1.5, -.72), (1.75, -.72))],
           [(.5, .2), (.5, .18), (.36, .14), (.25, .11), (.12, .07)], jaw, 12, box=1.35)
    p.blade("Plate", h+V((0, 1.75, .34)), h+V((0, -.35, .78)), .3, .14, (1, 0, 0), head, .55)
    for sg in (-1, 1):
        p.blade("Plate", h+V((sg*.4, .85, .4)), h+V((sg*.75, -.35, .62)), .2, .1, (0, 0, 1), head)
        p.loft("Bone", catmull([h+V((sg*.42, -.05, .4)), h+V((sg*.9, -.55, .85)), h+V((sg*1.05, -1.2, 1.35)), h+V((sg*.75, -1.75, 1.95))], 9),
               [.17, .165, .15, .135, .115, .095, .07, .045, .012], head, 8)
        p.blade("Bone", h+V((sg*.58, .0, .02)), h+V((sg*1.3, -.7, .12)), .13, .07, (0, 0, 1), head)
        p.gem("Star", h+V((sg*.5, .78, .3)), .13, head, 8, 5, (.55, 1.4, .7))
        for k in range(5):
            y = .8+.23*k
            w = .42-.055*k
            p.blade("Bone", h+V((sg*w, y, .06)), h+V((sg*w*.92, y+.04, -.3+.03*k)), .055, .045, (0, 1, 0), head)
            p.blade("Bone", h+V((sg*w*.85, y, -.5-.03*k)), h+V((sg*w*.8, y+.05, -.24-.03*k)), .05, .04, (0, 1, 0), jaw)
    c = h+V((0, 1.5, -.2))
    p.gem("Core", c, .23, star, 10, 6)
    for k in range(3):
        n = Euler((math.radians(18+k*52), math.radians(k*34), 0)).to_matrix() @ V((0, 0, 1))
        p.ring("Star", c, .4+.12*k, .02, star, n, 28, k*1.7, TAU*.78)
    for k in range(9):   # trapped pebbles
        a = TAU*k/9
        q = c+V((math.cos(a)*(.95+.12*(k % 3)), math.sin(a)*(.95+.1*(k % 2)), .28*math.sin(a*2)))
        p.blade("Plate", q-V((0, 0, .09)), q+V((.03, .02, .13)), .075, .06, (1, 0, 0), star)
    p.build()

    def swim(t, put, amp, cycles, heave):
        put("Root", loc=(0, 0, 0), rot=(0, 0, 0))
        for i, b in enumerate(chain):
            put(b, rot=(amp*.45*wave(t, cycles, -i*.09+.2), 0, amp*wave(t, cycles, -i*.11)), loc=(0, 0, heave*wave(t, cycles) if i == 0 else 0))
        put(head, rot=(-3*wave(t, cycles, -.8), 0, -amp*.7*wave(t, cycles, -1)))
        put(jaw, rot=(-3-3*wave(t, cycles, .3), 0, 0))
        put(star, rot=(0, 360*t, 0), scale=1+.05*wave(t, 2))
    p.clip("Idle", 4, lambda t, s: swim(t, s, 2.6, 1, .1))
    p.clip("Move", 1.6, lambda t, s: swim(t, s, 7, 1, .16))

    def hatch(t, put):
        up = span(t, .0, .5)
        for i, b in enumerate(chain):
            put(b, rot=(0, 0, (1-up)*(16-i)), scale=.35+.65*span(t, .02*i, .32+.02*i))
        bite = span(t, .62, .68)
        put(head, rot=(26*bump(t, .3, .55, .66)-10*bump(t, .64, .69, .85), 0, 0))
        put(jaw, rot=(-34*span(t, .3, .55)*(1-bite)-3*bite, 0, 0))
        put(star, loc=(0, 0, 0), rot=(0, 720*ease(t), 0), scale=.01+.99*span(t, .15, .5)+.5*bump(t, .64, .68, .8))
    p.clip("Hatch", 4.5, hatch, {"StarStops": .5, "Bite": .67, "Hold": .8})

    def skill(t, put):
        wind, bite, rest = span(t, 0, .45), span(t, .5, .56), span(t, .7, 1)
        k = wind*(1-bite)
        for i, b in enumerate(chain):
            put(b, rot=(-3.4*k+4*bite*(1-rest), 0, (5*k-3*bite*(1-rest))*(1 if i % 2 else .4)))
        put(head, rot=(20*k-24*bite*(1-rest), 0, 0))
        put(jaw, rot=(-36*k-3*(1-k), 0, 0))
        put(star, rot=(0, 1080*t, 0), scale=1+.7*k+.9*bump(t, .5, .56, .75))
    p.clip("Skill", 2.4, skill, {"Anticipation": .0, "Impact": .55, "Recovery": .7})
    return p


def jackal():
    """Lean obsidian sprinter, red glass teeth, cuts of light along the ribs."""
    p = Pet("RedlineJackal", {
        "Obsidian": ("221E2A", .6, .24, 0, 1), "Armor": ("3A3440", .8, .3, 0, 1), "Red": ("FF1228", 0, .2, 2.4, 1)})
    p.bone("Root", (0, 0, 0), (0, .5, 0))
    hip, mid, chest, neck0 = V((0, -1.25, 2.02)), V((0, -.35, 2.08)), V((0, .7, 2.1)), V((0, 1.25, 2.45))
    p.bone("Hips", hip, mid, "Root")
    p.bone("Chest", mid, neck0-V((0, .2, .2)), "Hips")
    p.bone("Neck", neck0-V((0, .2, .2)), (0, 1.95, 3.15), "Chest")
    p.bone("Head", (0, 1.95, 3.15), (0, 3.0, 3.1), "Neck")
    p.bone("Jaw", (0, 2.1, 2.95), (0, 3.0, 2.8), "Head")
    p.loft("Obsidian", catmull([(0, -1.62, 2.05), (0, -1.2, 2.08), (0, -.45, 2.12), (0, .25, 2.05), (0, .85, 2.08), (0, 1.3, 2.35)], 17),
           [(.12+.36*math.sin(math.pi*min(1, .12+i/19))**.7*(1.12 if i > 9 else .82 if 5 < i < 10 else .95),
             .14+.46*math.sin(math.pi*min(1, .12+i/19))**.7*(1.25 if i > 9 else .7 if 5 < i < 10 else .85)) for i in range(17)],
           ["Hips", "Chest"], 12, box=1.25)
    p.loft("Obsidian", catmull([(0, 1.0, 2.25), (0, 1.45, 2.65), (0, 1.8, 3.05), (0, 2.05, 3.2)], 8),
           [(.4, .5), (.36, .44), (.32, .38), (.29, .33), (.27, .3), (.27, .29), (.28, .29), (.28, .28)], ["Chest", "Neck"], 12, box=1.2)
    p.loft("Obsidian", [(0, 1.9, 3.2), (0, 2.1, 3.28), (0, 2.4, 3.24), (0, 2.75, 3.12), (0, 3.15, 3.05), (0, 3.38, 3.03)],
           [(.24, .25), (.33, .29), (.29, .23), (.18, .15), (.13, .11), (.07, .06)], "Head", 10, box=1.4)
    p.loft("Obsidian", [(0, 2.15, 2.98), (0, 2.55, 2.9), (0, 2.95, 2.86), (0, 3.22, 2.87)],
           [(.2, .09), (.16, .07), (.1, .055), (.05, .035)], "Jaw", 10, box=1.4)
    for sg in (-1, 1):
        p.bone(f"Ear{'LR'[sg > 0]}", (sg*.2, 2.0, 3.45), (sg*.42, 1.75, 4.5), "Head")
        p.blade("Obsidian", (sg*.19, 2.05, 3.4), (sg*.44, 1.62, 4.72), .2, .08, (.35, 1, 0), f"Ear{'LR'[sg > 0]}", .3)
        p.blade("Red", (sg*.24, 2.12, 3.55), (sg*.42, 1.74, 4.4), .085, .07, (.35, 1, 0), f"Ear{'LR'[sg > 0]}", .3)
        p.blade("Red", (sg*.3, 2.22, 3.36), (sg*.17, 2.68, 3.24), .05, .05, (0, 0, 1), "Head", .3)
        for k in range(6):
            y, w = 2.66+.11*k, .135-.013*k
            p.blade("Red", (sg*w, y, 3.0), (sg*w*.9, y+.03, 2.82+.012*k), .035, .03, (0, 1, 0), "Head")
            if k < 5: p.blade("Red", (sg*w*.8, y-.03, 2.9), (sg*w*.75, y, 3.02), .03, .025, (0, 1, 0), "Jaw")
        p.blade("Armor", (sg*.15, 2.02, 3.5), (sg*.3, 2.62, 3.36), .1, .045, (1, 0, 0), "Head", .4)      # brow
        p.blade("Armor", (sg*.27, 1.95, 3.1), (sg*.13, 2.85, 3.0), .11, .04, (0, 0, 1), "Head", .3)      # cheek
        p.blade("Armor", (sg*.05, 2.7, 3.22), (sg*.03, 3.3, 3.1), .05, .025, (1, 0, 0), "Head", .3)      # muzzle
        p.gem("Red", (sg*.05, 3.36, 3.05), .022, "Head", 6, 4)
        for k in range(3):   # layered shoulder and thigh plates
            p.blade("Armor", (sg*(.44+.03*k), 1.0-.16*k, 2.1-.12*k), (sg*(.55+.03*k), .35-.2*k, 2.35-.1*k), .16-.02*k, .05, (0, 0, 1), "Chest", .4)
            p.blade("Armor", (sg*(.38+.03*k), -.95-.1*k, 2.0-.12*k), (sg*(.47+.03*k), -1.6-.12*k, 2.3-.12*k), .15-.02*k, .05, (0, 0, 1), "Hips", .4)
        for k in range(5):   # neck blades
            y = 1.25+.17*k
            p.blade("Obsidian", (sg*.2, y, 2.62+.2*k), (sg*.34, y-.42, 2.86+.2*k), .07, .03, (0, 1, 0), "Neck")
        for k in range(4):  # the five frames: slanted cuts along the ribs
            y = .82-.36*k
            p.blade("Red", (sg*(.47-.035*k), y+.12, 2.42), (sg*(.42-.03*k), y-.2, 1.78), .035, .06, (0, 1, 0), "Chest" if y > -.35 else "Hips", .5)
        p.blade("Armor", (sg*.4, 1.12, 2.25), (sg*.62, -.1, 2.75), .3, .09, (0, 0, 1), "Chest", .4)
        p.blade("Armor", (sg*.34, -.95, 2.15), (sg*.5, -1.95, 2.6), .27, .08, (0, 0, 1), "Hips", .4)
    for k in range(9):
        y = 1.55-.36*k
        z = 2.95-.0*k if k == 0 else 2.62-.012*k*k
        p.blade("Armor", (0, y, z-.18), (0, y-.55, z+.42-.03*k), .13, .05, (0, 1, 0), "Neck" if k == 0 else "Chest" if y > -.35 else "Hips")
    legs = {}
    for front in (True, False):
        for sg in (-1, 1):
            tag = ("F" if front else "B")+"LR"[sg > 0]
            x = sg*(.36 if front else .33)
            j = [V((x, .85, 2.05)), V((x*1.12, .62, 1.22)), V((x*1.1, .82, .42)), V((x*1.1, 1.12, .1))] if front else \
                [V((x, -1.2, 2.05)), V((x*1.15, -.82, 1.25)), V((x*1.12, -1.55, .62)), V((x*1.12, -1.22, .1))]
            par, legs[tag] = ("Chest" if front else "Hips"), []
            for n, (a, b) in enumerate(zip(j, j[1:])):
                par = p.bone(f"{tag}{n+1}", a, b, par)
                legs[tag].append(par)
            p.loft("Obsidian", catmull([j[0]+V((0, 0, .2)), j[0].lerp(j[1], .45), j[1]], 6), [(.12, .2), (.2, .34), (.2, .32), (.16, .24), (.12, .16), (.1, .12)], legs[tag][0], 9, up=(1, 0, 0))
            p.loft("Obsidian", [j[1]+V((0, 0, .06)), j[1].lerp(j[2], .4), j[2]], [(.11, .13), (.08, .11), (.06, .07)], legs[tag][1], 8, up=(1, 0, 0))
            p.loft("Obsidian", [j[2]+V((0, 0, .04)), j[3]+V((0, .02, .02)), j[3]+V((0, .22, -.04))], [(.065, .075), (.09, .085), (.06, .04)], legs[tag][2], 8, up=(1, 0, 0))
            for c in (-1, 0, 1):
                p.blade("Red", j[3]+V((c*.055, .18, -.02)), j[3]+V((c*.075, .4, -.08)), .025, .03, (1, 0, 0), legs[tag][2])
            p.blade("Armor", j[1]+V((sg*.08, .1, -.05)), j[1]+V((sg*.12, -.3, .3)), .09, .04, (0, 0, 1), legs[tag][1])
    tail, prev, pts = [], "Hips", catmull([(0, -1.55, 2.15), (0, -2.2, 2.2), (0, -2.9, 2.6), (0, -3.5, 3.3)], 13)
    for i in range(4):
        prev = p.bone(f"Tail{i+1}", pts[i*3], pts[i*3+3], prev)
        tail.append(prev)
    p.loft("Obsidian", pts, [.1, .11, .12, .14, .16, .18, .19, .19, .17, .14, .1, .06, .01], tail, 9)
    for i in range(3, 12, 2):
        for sg in (-1, 1):
            p.blade("Red" if i > 8 else "Armor", pts[i], pts[i]+V((sg*.3, -.5, .12)), .1, .03, (0, 0, 1), tail[min(3, i//3)])
    p.build()

    def base(put, breathe, tailamp, t, cyc):
        put("Chest", rot=(breathe, 0, 0))
        for i, b in enumerate(tail): put(b, rot=(4*wave(t, cyc, -.1*i), 0, tailamp*wave(t, cyc, -.13*i)))

    def idle(t, put):
        base(put, 1.4*wave(t, 2), 9, t, 1)
        put("Neck", rot=(-1.5*wave(t, 2), 0, 0))
        tilt = bump(t, .5, .6, .85)
        put("Head", rot=(0, 16*tilt, 10*tilt))
        put("EarL", rot=(0, 0, 14*bump(t, .3, .34, .4)))
        put("EarR", rot=(0, 0, -14*bump(t, .42, .46, .52)))
        put("Jaw", rot=(-3, 0, 0))

    def run(t, put, power=1):
        flex = wave(t)
        put("Root", loc=(0, 0, .22*power*abs(wave(t, .5, .1))))
        put("Hips", rot=(12*power*flex, 0, 0))
        put("Chest", rot=(-16*power*flex, 0, 0))
        put("Neck", rot=(-14+8*flex, 0, 0))
        put("Head", rot=(10-6*flex, 0, 0))
        put("Jaw", rot=(-10, 0, 0))
        for i, b in enumerate(tail): put(b, rot=(-10+7*wave(t, 1, -.12*i), 0, 0))
        for tag, bones in legs.items():
            f = tag[0] == "F"
            ph = (.0 if f else .45)+(.06 if tag[1] == "R" else 0)
            put(bones[0], rot=(44*power*wave(t, 1, ph), 0, 0))
            put(bones[1], rot=((26 if f else -30)*power*max(0, wave(t, 1, ph+.25))*(-1 if f else 1), 0, 0))
            put(bones[2], rot=(24*power*wave(t, 1, ph+.4), 0, 0))
        for e in ("EarL", "EarR"): put(e, rot=(-26, 0, 0))
    p.clip("Idle", 4, idle)
    p.clip("Move", .5, run, step=1)

    def hatch(t, put):
        # Already sitting there. One tap, then a stand and a snap of the jaws.
        sit = 1-span(t, .62, .72)
        put("Root", scale=.01 if t < .28 else 1)
        put("Hips", rot=(26*sit, 0, 0), loc=(0, 0, -.62*sit))
        put("Chest", rot=(4*sit, 0, 0))
        for s in "LR":
            put("B"+s+"1", rot=(-44*sit, 0, 0)); put("B"+s+"2", rot=(58*sit, 0, 0)); put("B"+s+"3", rot=(-38*sit, 0, 0))
        tap = bump(t, .4, .46, .5)+bump(t, .5, .54, .6)
        put("FR1", rot=(48*tap, 0, 0)); put("FR2", rot=(-34*tap, 0, 0))
        put("Head", rot=(-14*tap+12*bump(t, .72, .78, .9), 14*bump(t, .3, .38, .5), 0))
        put("Jaw", rot=(-26*bump(t, .72, .78, .84)-2, 0, 0))
        for i, b in enumerate(tail): put(b, rot=(0, 0, 12*wave(t, 2, -.13*i)))
    p.clip("Hatch", 3.6, hatch, {"Appear": .28, "Tap": .46, "Ribbons": .54, "Snap": .78})

    def skill(t, put):
        # Coil, five strikes on the beat, land.
        coil = bump(t, 0, .2, .28)
        if t < .28 or t > .85:
            land = bump(t, .85, .88, 1)
            put("Hips", rot=(14*coil, 0, 0), loc=(0, 0, -.45*coil-.25*land))
            put("Chest", rot=(-16*coil, 0, 0), loc=(0, 0, -.1*coil))
            for a in "FB":
                for s in "LR": put(a+s+"1", rot=(-30*coil-14*land, 0, 0)); put(a+s+"2", rot=((-1 if a == "F" else 1)*(44*coil+20*land), 0, 0))
            put("Head", rot=(10*coil, 0, 0)); put("Jaw", rot=(-14*coil-3, 0, 0))
        else:
            u = (t-.28)/.57*5
            run((u*.5) % 1, put, 1.25)
            put("Jaw", rot=(-34*(1-ease(u % 1)), 0, 0))
            put("Head", rot=(18*(1-ease(u % 1)), 0, (14 if int(u) % 2 else -14)*(1-u % 1)))
    p.clip("Skill", 2, skill, {"Anticipation": 0, "Impact": .28, "Strike5": .74, "Recovery": .85}, step=1)
    return p


def moth():
    """Black moth, folding stained-glass wings, a furnace in its chest."""
    p = Pet("CathedralMoth", {
        "Velvet": ("17131C", .1, .85, 0, 1), "Lead": ("2C2733", .85, .35, 0, 1), "Brass": ("C8954A", .95, .28, 0, 1),
        "PaneAmber": ("FF9A1F", 0, .12, .45, .92), "PaneRose": ("D81E63", 0, .12, .45, .92),
        "PaneBlue": ("1F49D8", 0, .12, .45, .92), "Furnace": ("FF8A2B", 0, .3, 12, 1)})
    p.bone("Root", (0, 0, 0), (0, .5, 0))
    z = 2.3
    p.bone("Thorax", (0, -.35, z), (0, .55, z), "Root")
    p.bone("Abdomen1", (0, -.35, z), (0, -1.0, z-.12), "Thorax")
    p.bone("Abdomen2", (0, -1.0, z-.12), (0, -1.75, z-.38), "Abdomen1")
    p.bone("Head", (0, .55, z), (0, 1.1, z+.05), "Thorax")
    p.bone("Furnace", (0, .2, z-.42), (0, .2, z-.05), "Thorax")
    p.loft("Velvet", [(0, -.45, z), (0, -.2, z+.03), (0, .15, z+.05), (0, .45, z+.03), (0, .62, z)], [(.3, .3), (.5, .5), (.56, .55), (.44, .44), (.24, .26)], "Thorax", 14)
    rng = random.Random(9)
    for k in range(54):  # fur collar
        a = TAU*rng.random()
        y = rng.uniform(.1, .52)
        d = V((math.cos(a), 0, math.sin(a)))
        if d.z < -.55: continue
        b = V((0, y, z+.03))+d*.42
        p.blade("Velvet", b, b+d*rng.uniform(.2, .36)+V((0, rng.uniform(-.28, .05), 0)), .07, .04, (0, 1, 0), "Thorax")
    ab = catmull([(0, -.4, z), (0, -.95, z-.1), (0, -1.45, z-.26), (0, -1.95, z-.52)], 12)
    p.loft("Velvet", ab, [(.32+.08*math.sin(i*2.1)*(i < 10))*(1-(i/11)**2.4)+.02 for i in range(12)], ["Abdomen1", "Abdomen2"], 14)
    for i in (2, 4, 6, 8):
        t = (ab[i+1]-ab[i-1]).normalized()
        p.ring("Brass", ab[i], .37-.02*i, .035, "Abdomen1" if i < 6 else "Abdomen2", t, 18)
    p.gem("Velvet", (0, .84, z+.04), .3, "Head", 12, 8, (1, .95, .95), True)
    p.gem("Furnace", (0, .2, z-.34), .25, "Furnace", 10, 6)
    for k in range(6):   # lantern cage around the furnace
        a = TAU*k/6
        q = lambda r, h: V((math.cos(a)*r, .2+math.sin(a)*r, z+h))
        p.loft("Brass", catmull([q(.24, -.02), q(.4, -.34), q(.22, -.68), q(.02, -.78)], 7), [.032]*7, "Thorax", 6)
    for sg in (-1, 1):
        s = "LR"[sg > 0]
        p.gem("Furnace", (sg*.2, 1.0, z+.08), .105, "Head", 8, 5, (.8, .8, 1))
        ant = catmull([V((sg*.12, 1.02, z+.25)), V((sg*.38, 1.4, z+.65)), V((sg*.85, 1.6, z+.95)), V((sg*1.3, 1.5, z+1.05))], 13)
        p.bone("Antenna"+s, ant[0], ant[-1], "Head")
        p.loft("Brass", ant, [.035-.002*i for i in range(13)], "Antenna"+s, 6)
        for i in range(2, 13):
            for e in (-1, 1):
                p.blade("Velvet", ant[i], ant[i]+V((sg*.1, .22*e, -.16)), .035, .012, (1, 0, 0), "Antenna"+s)
        for k in range(3):
            y = .4-.3*k
            leg = [V((sg*.3, y, z-.35)), V((sg*.75, y+.12-.12*k, z-.5)), V((sg*.8, y+.18-.3*k, z-1.15)), V((sg*.95, y+.3-.35*k, z-1.35))]
            p.bone(f"Leg{s}{k+1}", leg[0], leg[-1], "Thorax")
            p.loft("Velvet", catmull(leg, 9), [.055, .055, .05, .05, .04, .035, .03, .025, .012], f"Leg{s}{k+1}", 6)
        # Wings: a fan of tapered glass lights between lead ribs, like a rose window opened flat.
        for wing, hinge, size, a0, a1, ribs in (("Fore", V((sg*.42, .25, z+.18)), 4.3, 74, 2, 7), ("Hind", V((sg*.4, -.15, z+.1)), 3.1, -8, -76, 6)):
            inner, outer = f"{wing}{s}1", f"{wing}{s}2"
            am = math.radians((a0+a1)/2)
            d = V((sg*math.cos(am), math.sin(am), .06))
            p.bone(inner, hinge, hinge+d*size*.45, "Thorax")
            p.bone(outer, hinge+d*size*.45, hinge+d*size, inner)
            def at(k, r):
                a = math.radians(a0+(a1-a0)*k/ribs)
                edge = size*(.74+.26*math.sin(math.pi*(k+.35)/(ribs+.7))+(.1 if k == 1 and wing == "Fore" else 0))
                scallop = .05*size*math.cos(TAU*k)*(r > .99)
                return hinge+V((sg*math.cos(a), math.sin(a), .05+.12*r))*(edge*r-scallop+.0)
            wt = lambda r: {inner: 1.0} if r < .38 else {outer: 1.0} if r > .56 else {inner: (.56-r)/.18, outer: (r-.38)/.18}
            rad = (.1, .3, .5, .72, .9, 1.0)
            for k in range(ribs):
                for i in range(len(rad)-1):
                    r0, r1 = rad[i]+.012, rad[i+1]-.012
                    ins = lambda kk, rr, o: at(kk, rr).lerp(at(k+.5, rr), o)
                    arch = i == len(rad)-2
                    pts, rs = [ins(k, r0, .07), ins(k, r1, .07)], [r0, r1]
                    if arch: pts.append(at(k+.5, r1+.055)); rs.append(r1)
                    pts += [ins(k+1, r1, .07), ins(k+1, r0, .07)]; rs += [r1, r0]
                    n, th = len(pts), V((0, 0, .022))
                    v = [q+th for q in pts]+[q-th for q in pts]
                    f = [tuple(range(n)), tuple(reversed(range(n, 2*n)))]+[(j, (j+1) % n, n+(j+1) % n, n+j) for j in range(n)]
                    eye = wing == "Fore" and i == 2 and k in (2, 3, 4)
                    mat = "PaneAmber" if eye or (i+k) % 4 == 0 else "PaneRose" if (i+k*2) % 3 == 0 else "PaneBlue"
                    p.add(mat, v, f, [wt(x) for x in rs]*2, False)
            for k in range(ribs+1):
                line = [at(k, r) for r in (.04, .2, .38, .47, .56, .75, 1.0)]
                self_w = [wt(r) for r in (.04, .2, .38, .47, .56, .75, 1.0) for _ in range(6)]
                rr = .075 if k == 0 and wing == "Fore" else .045
                p.loft("Lead", line, [rr*1.3, rr*1.1, rr, rr*.95, rr*.9, rr*.75, rr*.5], inner, 6)
                g = p.geo["Lead"].pop(); p.geo["Lead"].append((g[0], g[1], self_w, True))
            for r in rad[1:-1]:
                line = [at(k/2, r) for k in range(2*ribs+1)]
                p.loft("Lead", line, [.034]*len(line), inner, 5)
                g = p.geo["Lead"].pop(); p.geo["Lead"].append((g[0], g[1], [wt(r)]*len(g[0]), True))
            line = []
            for k in range(ribs):
                line += [at(k, 1.0), at(k+.5, 1.06)]
            line.append(at(ribs, 1.0))
            p.loft("Brass", line, [.05]*len(line), outer, 6)
    p.build()

    # Hinge axes differ per side, so fold wings about the body's long axis.
    def flap(put, up, tip, sweep=0):
        for s, sg in (("L", -1), ("R", 1)):
            for w, k in (("Fore", 1), ("Hind", .85)):
                put(f"{w}{s}1", rot=world_turn(p, f"{w}{s}1", (0, -sg*up*k, sg*sweep)))
                put(f"{w}{s}2", rot=world_turn(p, f"{w}{s}2", (0, -sg*tip*k, 0)))

    def common(put, t, cyc):
        put("Abdomen1", rot=(4*wave(t, cyc, .2), 0, 0)); put("Abdomen2", rot=(6*wave(t, cyc, .1), 0, 0))
        for s in "LR":
            put("Antenna"+s, rot=(5*wave(t, cyc, .3), 0, 0))
            for k in (1, 2, 3): put(f"Leg{s}{k}", rot=(3*wave(t, cyc, .1*k), 0, 0))
        put("Furnace", scale=1+.12*wave(t, cyc*2))
    def idle(t, put):
        common(put, t, 1); put("Thorax", loc=(0, 0, .14*wave(t)))
        flap(put, 20+13*wave(t, 1, .1), 7*wave(t, 1, -.08))
    def fly(t, put):
        common(put, t, 1); put("Thorax", rot=(-8, 0, 0), loc=(0, 0, -.2*wave(t)))
        flap(put, 14+40*wave(t), 20*wave(t, 1, -.18))
    p.clip("Idle", 4, idle)
    p.clip("Move", .9, fly, step=1)

    def hatch(t, put):
        common(put, t, 2)
        fall = span(t, .15, .5)
        put("Thorax", loc=(0, 0, 3.2*(1-fall)))
        opened = span(t, .62, .8)
        # The vaulted ceiling folds down around the shell, then opens as wings.
        flap(put, -52*fall*(1-opened)+16*opened, -30*fall*(1-opened), 0)
        put("Furnace", scale=.05+1.0*span(t, .54, .6)+.7*bump(t, .54, .6, .74))
        put("LegR1", rot=(24*bump(t, .84, .9, .97), 0, 0))
    p.clip("Hatch", 4.8, hatch, {"CeilingFolds": .3, "Lands": .5, "Ignites": .6, "Opens": .8, "ShellTips": .9})

    def skill(t, put):
        common(put, t, 2)
        gather, strike, rest = span(t, 0, .42), span(t, .46, .56), span(t, .72, 1)
        k, h = gather*(1-strike), strike*(1-rest)
        flap(put, 74*k-34*h+14*(1-k-h if k+h < 1 else 0), 24*k-26*h, 0)
        put("Thorax", rot=(14*k-16*h, 0, 0), loc=(0, 0, .5*k-.25*h))
        put("Furnace", scale=1+.6*k+.9*bump(t, .46, .56, .75))
    p.clip("Skill", 2.4, skill, {"Anticipation": 0, "Impact": .55, "Recovery": .72})
    return p


def world_turn(p, bone, deg):
    """Euler for a pose bone that equals a rotation about the creature's own axes."""
    rest = p.rig.data.bones[bone].matrix_local.to_3x3()
    q = Euler([math.radians(d) for d in deg]).to_matrix()
    return [math.degrees(a) for a in (rest.inverted() @ q @ rest).to_euler('XYZ')]


def hydra():
    """Three angular broadcast heads on cable necks over a floating chrome body."""
    p = Pet("DeadChannelHydra", {
        "Chrome": ("B9C4CF", 1, .14, 0, 1), "Shell": ("1B2229", .7, .35, 0, 1), "Cable": ("0E1215", .3, .5, 0, 1),
        "Cyan": ("12E6CC", 0, .2, 2.2, 1), "Magenta": ("FF1F9E", 0, .2, 2.2, 1), "Acid": ("DFF52A", 0, .2, 2, 1)})
    p.bone("Root", (0, 0, 0), (0, .5, 0))
    c = V((0, -.3, 1.75))
    p.bone("Body", c, c+V((0, .8, 0)), "Root")
    p.gem("Chrome", c, .86, "Body", 6, 4, (1, 1.25, .78))
    p.ring("Shell", c, 1.08, .15, "Body", (0, .12, 1), 6)
    p.ring("Cyan", c+V((0, 0, .17)), 1.08, .03, "Body", (0, .12, 1), 6)
    p.bone("Dial", c, c+V((0, 0, .8)), "Body")
    p.ring("Chrome", c-V((0, 0, .55)), .62, .07, "Dial", (0, 0, 1), 24)
    for k in range(8):
        a = TAU*k/8
        d = V((math.cos(a), math.sin(a), 0))
        p.blade("Chrome" if k % 2 else "Shell", c+d*.55-V((0, 0, .55)), c+d*(.95 if k % 2 else .75)-V((0, 0, 1.35 if k % 2 else 1.05)), .13, .05, (-d.y, d.x, 0), "Dial")
    for sg in (-1, 1):   # chrome claws, one reaches out of the empty pedestal
        s = "LR"[sg > 0]
        a, b, e = c+V((sg*.85, .35, 0)), c+V((sg*1.5, .85, -.15)), c+V((sg*1.3, 1.6, -.4))
        p.bone("Arm"+s, a, b, "Body"); p.bone("Claw"+s, b, e, "Arm"+s)
        p.loft("Cable", catmull([a, a.lerp(b, .5)+V((sg*.1, 0, .16)), b], 7), [.1]*7, "Arm"+s, 8)
        p.gem("Chrome", b, .2, "Claw"+s, 6, 4)
        for k in (-1, 0, 1):
            m = b.lerp(e, .5)+V((k*.2, 0, .1))
            p.blade("Chrome", b, e+V((k*.2, 0, 0)), .075, .06, (1, 0, 0), "Claw"+s, .45, V((k*.12, 0, .14)))
    heads = {}
    for tag, glow, tip, bend, size in (("A", "Cyan", V((0, 1.3, 4.0)), V((0, -.75, 1.2)), 1.0),
                                       ("B", "Magenta", V((-1.55, 1.25, 3.1)), V((-1.15, -.5, .75)), .85),
                                       ("C", "Acid", V((1.45, 1.5, 2.65)), V((1.2, -.25, .5)), .7)):
        base = c+V((tip.x*.22, .15, .45))
        line = catmull([base, base+bend, tip-V((0, .75, -.1)), tip], 17)
        prev, chain = "Body", []
        for i in range(4):
            prev = p.bone(f"Neck{tag}{i+1}", line[i*4], line[i*4+4], prev)
            chain.append(prev)
        p.loft("Cable", line, [.13*size+.02]*17, chain, 9)
        for sg in (-1, 1):   # twisted signal wires
            tw = [q+V((math.cos(i*.9+sg)*.17*size, math.sin(i*.9+sg)*.1, math.sin(i*.9+sg)*.17*size)) for i, q in enumerate(line)]
            p.loft(glow if sg > 0 else "Chrome", tw, [.028]*17, chain, 5)
        for i in range(1, 16, 2):
            t = (line[i+1]-line[i-1]).normalized()
            p.ring("Chrome", line[i], .17*size+.02, .035, chain[min(3, i//4)], t, 10)
        hb = p.bone("Head"+tag, tip, tip+V((0, 1.1*size, 0)), prev)
        jb = p.bone("Jaw"+tag, tip+V((0, .15*size, -.18*size)), tip+V((0, 1.2*size, -.4*size)), hb)
        q = lambda x, y, h: tip+V((x, y, h))*size
        p.loft("Chrome", [q(0, -.2, 0), q(0, .15, .12), q(0, .65, .12), q(0, 1.35, .0)], [(.24*size, .26*size), (.46*size, .36*size), (.38*size, .25*size), (.1*size, .07*size)], hb, 4+2, box=1.0, smooth=False)
        p.loft("Shell", [q(0, .1, -.24), q(0, .6, -.34), q(0, 1.2, -.36)], [(.32*size, .1*size), (.26*size, .08*size), (.07*size, .04*size)], jb, 6, smooth=False)
        p.blade("Shell", q(0, .55, .32), q(0, -.75, .72), .24*size, .08*size, (1, 0, 0), hb)
        for sg in (-1, 1):
            p.blade("Chrome", q(sg*.38, .1, .2), q(sg*.85, -.75, .62), .15*size, .05*size, (0, 0, 1), hb)
            p.blade(glow, q(sg*.36, .62, .2), q(sg*.42, .08, .28), .075*size, .06*size, (0, 0, 1), hb, .5)
            for k in range(4):
                p.blade(glow, q(sg*(.3-.06*k), .62+.17*k, -.08), q(sg*(.28-.06*k), .66+.17*k, -.27), .035*size, .03*size, (0, 1, 0), hb)
        p.loft("Chrome", [q(0, -.05, .3), q(0, -.25, 1.0)], [.025*size, .015*size], hb, 5)
        p.gem(glow, q(0, -.25, 1.04), .07*size, hb, 6, 4)
        heads[tag] = (chain, hb, jb)
    p.build()

    def sway(put, t, amp, cyc, lag=.12):
        put("Dial", rot=(0, 360*t, 0))
        for k, (tag, (chain, hb, jb)) in enumerate(heads.items()):
            u = t-lag*k
            for i, b in enumerate(chain): put(b, rot=(amp*.6*wave(u, cyc, -.1*i), 0, amp*wave(u, cyc, .25-.12*i)))
            put(hb, rot=(-amp*wave(u, cyc, -.4), 0, 0)); put(jb, rot=(-4-3*wave(u, cyc*2), 0, 0))
    def idle(t, put):
        sway(put, t, 4, 1); put("Body", loc=(0, 0, .13*wave(t)))
        for k, (tag, (_, hb, _j)) in enumerate(heads.items()):   # the same curious tilt, one beat after the last
            put(hb, rot=(0, 24*bump(t, .3+.14*k, .37+.14*k, .52+.14*k), 0))
        for s in "LR": put("Arm"+s, rot=(5*wave(t, 1, .2), 0, 0)); put("Claw"+s, rot=(8*wave(t, 1, .1), 0, 0))
    def move(t, put):
        sway(put, t, 9, 1); put("Body", rot=(-12, 0, 0), loc=(0, 0, .16*wave(t)))
        for s in "LR": put("Arm"+s, rot=(-18+6*wave(t), 0, 0)); put("Claw"+s, rot=(-14, 0, 0))
    p.clip("Idle", 4, idle)
    p.clip("Move", 1.2, move)

    def hatch(t, put):
        sway(put, t, 3, 2)
        reach = bump(t, .12, .28, .5)
        put("Body", loc=(0, -1.6*(1-span(t, .4, .58)), 0), scale=.25+.75*span(t, .4, .58))
        put("ArmR", rot=(30*reach, 0, 0), scale=1+1.2*reach); put("ClawR", rot=(-26*reach, 0, 0))
        for k, (tag, (chain, hb, jb)) in enumerate(heads.items()):
            out = span(t, .5+.06*k, .62+.06*k)
            for b in chain: put(b, rot=(-13*(1-out), 0, 0))
            put(hb, rot=(0, 26*bump(t, .68+.06*k, .73+.06*k, .82+.06*k), 0))
            put(jb, rot=(-30*bump(t, .9, .94, .98) if tag == "C" else -4, 0, 0))
    p.clip("Hatch", 4.6, hatch, {"ClawReaches": .28, "DrawerPull": .4, "HeadsAppear": .62, "Tilts": .73, "StealsShell": .94})

    def skill(t, put):
        put("Dial", rot=(0, 900*ease(t), 0))
        put("Body", rot=(12*bump(t, 0, .25, .34)-10*bump(t, .3, .38, .9), 0, 0))
        for k, (tag, (chain, hb, jb)) in enumerate(heads.items()):
            hit = .34+.17*k   # three staggered echoes
            back, go = bump(t, 0, .26, hit), bump(t, hit-.05, hit+.03, hit+.24)
            for b in chain: put(b, rot=(9*back-15*go, 0, 0))
            put(hb, rot=(12*back+18*go, 0, 0)); put(jb, rot=(-36*go-4, 0, 0))
    p.clip("Skill", 2.6, skill, {"Anticipation": 0, "EchoA": .37, "EchoB": .54, "EchoC": .71, "Recovery": .9})
    return p


PETS = {"leviathan": leviathan, "jackal": jackal, "moth": moth, "hydra": hydra}


def stage(target, size):
    s = bpy.context.scene
    w = bpy.data.worlds.new("Night"); s.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = rgb("33405E")
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.1
    def light(kind, loc, power, color, sz):
        d = bpy.data.lights.new("L", 'AREA'); d.energy, d.color, d.size = power, rgb(color)[:3], sz
        o = bpy.data.objects.new("L", d); s.collection.objects.link(o)
        o.location = V(loc); o.rotation_euler = (V(target)-V(loc)).to_track_quat('-Z', 'Y').to_euler()
        return o
    light('key', (5, 8, 9), 1500, "FFF1DC", 4); light('rim', (-7, -6, 7), 3000, "9DBBFF", 4); light('fill', (-7, 7, 3), 500, "C9D8FF", 6)
    me = bpy.data.meshes.new("Floor"); me.from_pydata([(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [], [(0, 1, 2, 3)])
    fl = bpy.data.objects.new("Floor", me); s.collection.objects.link(fl); me.materials.append(material("Stage", "Floor", ("1C2333", .2, .4, 0, 1)))
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); s.collection.objects.link(cam); s.camera = cam
    cam.data.lens = 55
    cam.location = V(target)+V((.62, .95, .32)).normalized()*size
    cam.rotation_euler = (V(target)-cam.location).to_track_quat('-Z', 'Y').to_euler()
    return cam


def main():
    out = Path(sys.argv[1]).resolve(); out.mkdir(parents=True, exist_ok=True)
    only = sys.argv[sys.argv.index("--only")+1] if "--only" in sys.argv else None
    for key, make in PETS.items():
        if only and key != only: continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        s = bpy.context.scene
        s.render.fps = FPS
        pet = make()
        tris = sum(len(m.data.polygons) for m in pet.meshes)
        biggest = max(len(m.data.polygons) for m in pet.meshes)
        acts = [a for a in bpy.data.actions]
        assert biggest < 20000, "Roblox allows 20,000 triangles per mesh"
        for m in pet.meshes:
            assert all(v.groups for v in m.data.vertices), "unweighted vertex"
            assert all(len(v.groups) <= 4 for v in m.data.vertices)
        pet.rig.animation_data.action = bpy.data.actions[f"{pet.name}_Idle"]
        s.frame_end = 120; s.frame_set(1)
        lo = V((min((m.matrix_world @ V(c))[i] for m in pet.meshes for c in m.bound_box) for i in range(3)))
        hi = V((max((m.matrix_world @ V(c))[i] for m in pet.meshes for c in m.bound_box) for i in range(3)))
        print(f"{pet.name}: {tris} tris, {len(pet.meshes)} meshes, largest {biggest}, {len(pet.bones)} bones, {len(acts)} clips, size {[round(x, 1) for x in hi-lo]}", flush=True)
        bpy.ops.wm.save_as_mainfile(filepath=str(out/f"{pet.name}.blend"), compress=True)
        bpy.ops.export_scene.gltf(filepath=str(out/f"{pet.name}.glb"), export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_yup=True)
        if "--render" in sys.argv:
            try: bpy.ops.preferences.addon_enable(module="cycles")
            except Exception: pass
            s.render.engine = 'CYCLES'; s.cycles.samples = 16; s.cycles.use_denoising = True; s.cycles.device = 'CPU'
            s.view_settings.view_transform = 'AgX'
            s.render.resolution_x, s.render.resolution_y = 720, 540
            c = (lo+hi)/2
            stage(c, max(hi-lo)*2.0)
            for clip, t in (("Idle", 0), ("Move", .3), ("Hatch", .8), ("Skill", .56)):
                a = bpy.data.actions[f"{pet.name}_{clip}"]
                pet.rig.animation_data.action = a
                if hasattr(pet.rig.animation_data, "action_slot") and a.slots: pet.rig.animation_data.action_slot = a.slots[0]
                s.frame_set(1+round(t*(a.frame_range[1]-1)))
                s.render.filepath = str(out/f"{pet.name}_{clip}.png"); bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    main()
