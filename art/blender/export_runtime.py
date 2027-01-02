"""Turn the Blender pets into Luau data that src/client/PetMeshes.luau rebuilds in the client.

    python art/blender/export_runtime.py src/client/PetData [--only moth]

No Roblox upload is involved. Each bone carries rigid pieces, one per material. Faces that
span a joint are copied to both bones, so limbs overlap instead of opening a gap.
Blender (x, y, z) with a +Y nose becomes Roblox (x, z, -y) with a -Z nose.
"""
import base64, struct, sys
from pathlib import Path
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
import math
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_pets as B
from build_companions import COMPANIONS

AXES = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
SIZE = {"leviathan": .52, "jackal": .56, "moth": .56, "hydra": .54,
        "sproutling": .62, "lantern": .58, "comet": .62, "gull": .5}   # studs per authored unit
RATE = {"Idle": 10, "Move": 24, "Hatch": 15, "Skill": 24}
# Roblox material, reflectance
LOOK = {"Star": ("Neon", 0), "Core": ("Neon", 0), "Red": ("Neon", 0), "Furnace": ("Neon", 0), "Cyan": ("Neon", 0),
        "Magenta": ("Neon", 0), "Acid": ("Neon", 0), "Chrome": ("Metal", .28), "Brass": ("Metal", .12), "Lead": ("Metal", 0), "Iron": ("Metal", 0),
        "Plate": ("Metal", .08), "Armor": ("Metal", .08), "Obsidian": ("Glass", .1), "Shell": ("Metal", 0), "Velvet": ("Fabric", 0)}
UNIT = 1000        # stored positions are thousandths of a stud


GLOW = {"Star", "Core", "Red", "Furnace", "Cyan", "Magenta", "Acid"}
RAYS = [Vector((math.cos(i*2.399963)*math.sqrt(1-z*z), math.sin(i*2.399963)*math.sqrt(1-z*z), z))
        for i in range(20) for z in [(i+.5)/20]]


def light(pet):
    """Bake what a small scene cannot afford live: soft shadow, edge shine and glow spill, per vertex."""
    verts, tris, glows = [], [], {}
    for ob in pet.meshes:
        key, base = ob.name.split("_", 1)[1], len(verts)
        verts += [v.co.copy() for v in ob.data.vertices]
        tris += [tuple(base+i for i in p.vertices) for p in ob.data.polygons]
        if key in GLOW: glows.setdefault(key, []).extend(v.co.copy() for v in ob.data.vertices)
    tree = BVHTree.FromPolygons(verts, tris)
    spill = {}
    for key, pts in glows.items():
        kd = KDTree(len(pts))
        for i, p in enumerate(pts): kd.insert(p, i)
        kd.balance(); spill[key] = kd
    out = {}
    for ob in pet.meshes:
        me, key, rows = ob.data, ob.name.split("_", 1)[1], []
        sharp = [0.0]*len(me.vertices)      # how strongly each vertex sits on an outward crease
        faces = {}
        for p in me.polygons:
            for e in p.edge_keys: faces.setdefault(e, []).append(p)
        for (a, b), ps in faces.items():
            if len(ps) == 2:
                bend = ps[0].normal.angle(ps[1].normal, 0)
                if bend > .5 and (ps[1].center-ps[0].center).dot(ps[0].normal) < 0:
                    for v in (a, b): sharp[v] = max(sharp[v], min(1, bend/1.6))
        for i, v in enumerate(me.vertices):
            if key in GLOW: rows.append((1, 0, None)); continue
            n = v.normal
            t = n.orthogonal().normalized(); u = n.cross(t)
            hits = 0
            for r in RAYS:
                d = t*r.x+u*r.y+n*r.z
                if tree.ray_cast(v.co+n*.012, d, .55)[0] is not None: hits += 1
            shade = 1-.62*hits/len(RAYS)
            shade *= .86+.14*(n.z*.5+.5)                    # light from above
            shade = min(1.0, shade*.86+.30*sharp[i])         # worn, bright edges
            best, tint = 0, None
            for g, kd in spill.items():
                co, _, dist = kd.find(v.co)
                facing = max(.15, n.dot((co-v.co).normalized())) if dist > 1e-4 else 1
                w = math.exp(-dist/.16)*facing*.85
                if w > best: best, tint = w, g
            rows.append((shade, best, tint))
        out[ob.name] = rows
    return out


def linear(h): return [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]


def pieces(pet, scale):
    out = []
    baked = light(pet)
    for ob in pet.meshes:
        me = ob.data
        key = ob.name.split("_", 1)[1]
        names = [g.name for g in ob.vertex_groups]
        weights = [{names[g.group]: g.weight for g in v.groups} for v in me.vertices]
        me.calc_loop_triangles()
        rows, own = baked[ob.name], linear(pet.mats[key][0])
        by_bone = {}
        for t in me.loop_triangles:
            total = {}
            for i in t.vertices:
                for n, w in weights[i].items(): total[n] = total.get(n, 0)+w/3
            top = max(total, key=total.get)
            for n, w in total.items():
                if n == top or w >= .22: by_bone.setdefault(n, []).append(t)
        for bone, tris in by_bone.items():
            index, pos, nor, col, faces = {}, [], [], [], []
            for t in tris:
                f = []
                for vi, li in zip(t.vertices, t.loops):
                    n = AXES @ Vector(me.corner_normals[li].vector)
                    q = tuple(round(c*127) for c in n)
                    k = (vi, q)
                    if k not in index:
                        index[k] = len(pos)
                        pos.append((AXES @ me.vertices[vi].co)*scale); nor.append(q)
                        shade, w, tint = rows[vi]
                        c = [o*shade*1.12 for o in own]
                        if tint:
                            g = linear(pet.mats[tint][0]); c = [x*(1-w)+y*w for x, y in zip(c, g)]
                        # 32 levels a channel, packed in two bytes.
                        col.append(tuple(round(max(0, min(1, x))*31) for x in c))
                    f.append(index[k])
                faces.append(f)
            lo = Vector([min(p[i] for p in pos) for i in range(3)])
            hi = Vector([max(p[i] for p in pos) for i in range(3)])
            c = (lo+hi)/2     # center every piece so its pivot is unambiguous
            out.append(dict(bone=bone, mat=key, center=c, size=hi-lo, pos=[p-c for p in pos], nor=nor, col=col, faces=faces))
    return out


def tracks(pet, bones, scale):
    clips, scene, rig = [], bpy.context.scene, pet.rig
    for name, rate in RATE.items():
        act = bpy.data.actions[f"{pet.name}_{name}"]
        rig.animation_data.action = act
        if act.slots: rig.animation_data.action_slot = act.slots[0]
        a, b = act.frame_range
        seconds = (b-a)/B.FPS
        n = max(2, round(seconds*rate)+1)
        data = []
        for f in range(n):
            x = a+(b-a)*f/(n-1)
            scene.frame_set(int(x), subframe=x-int(x))
            for bone in bones:
                pb = rig.pose.bones[bone]
                d = pb.matrix @ pb.bone.matrix_local.inverted()
                loc, rot, sc = d.decompose()
                m = (AXES @ rot.to_matrix() @ AXES.transposed()).to_quaternion()
                p = (AXES @ loc)*scale
                s = max(.001, sum(sc)/3)
                data.append([round(c*UNIT) for c in p]+[round(c*32767) for c in (m.x, m.y, m.z, m.w)]+[round(s*8192)])
        clips.append((name, seconds, n, data))
    return clips


def main():
    out = Path(sys.argv[1]).resolve(); out.mkdir(parents=True, exist_ok=True)
    only = sys.argv[sys.argv.index("--only")+1] if "--only" in sys.argv else None
    for key, make in {**B.PETS, **COMPANIONS}.items():
        if only and only != key: continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.scene.render.fps = B.FPS
        pet, scale = make(), SIZE[key]
        bones = [b[0] for b in pet.bones]
        parts = pieces(pet, scale)
        blob = bytearray()
        head = []
        for p in parts:
            assert len(p["pos"]) < 60000 and len(p["faces"]) < 20000
            head.append((bones.index(p["bone"])+1, p["mat"], p["center"], p["size"], len(p["pos"]), len(p["faces"]), len(blob)))
            for v in p["pos"]: blob += struct.pack("<3h", *(round(c*UNIT) for c in v))
            for v in p["nor"]: blob += struct.pack("<3b", *v)
            for v in p["col"]: blob += struct.pack("<H", v[0]*1024+v[1]*32+v[2])
            for f in p["faces"]: blob += struct.pack("<3H", *f)
        clips = []
        for name, seconds, n, data in tracks(pet, bones, scale):
            clips.append((name, seconds, n, len(blob)))
            for row in data: blob += struct.pack("<8h", *row)
        text = base64.b64encode(blob).decode()
        colors = {k: v[0] for k, v in pet.mats.items()}
        f3 = lambda v: "{%s}" % ",".join(f"{c:.4f}".rstrip("0").rstrip(".") for c in v)
        lines = ["--!nocheck", "-- Generated by art/blender/export_runtime.py from original Blender source. Do not edit.", "return {",
                 f'name="{pet.name}",bones={len(bones)},unit={UNIT},', "looks={"]
        for k in {p["mat"]: 0 for p in parts}:
            m, r = LOOK.get(k, ("SmoothPlastic", .06 if k.startswith("Pane") else 0))
            lines.append(f' {k}={{color="{colors[k] if k in GLOW else "FFFFFF"}",material="{m}",reflect={r}}},')
        lines.append("},\n-- bone, look, center, size, vertices, triangles, byte offset\npieces={")
        lines += [f' {{{b},"{m}",{f3(c)},{f3(s)},{nv},{nf},{o}}},' for b, m, c, s, nv, nf, o in head]
        lines.append("},\n-- seconds, frames, byte offset\nclips={")
        lines += [f" {n}={{{s:.4g},{k},{o}}}," for n, s, k, o in clips]
        chunks = [text[i:i+160000] for i in range(0, len(text), 160000)]   # stay well under the script size limit
        lines.append(f"}},\nchunks={len(chunks)},\n}}\n")
        name = key.capitalize()
        for old in out.glob(f"{name}*.luau"): old.unlink()
        (out/f"{name}.luau").write_text("\n".join(lines))
        for i, c in enumerate(chunks, 1):
            body = "\n".join(f'"{c[j:j+4000]}",' for j in range(0, len(c), 4000))
            (out/f"{name}Data{i}.luau").write_text(f"--!nocheck\n-- Generated mesh and animation data for {name}. Do not edit.\nreturn table.concat({{\n{body}\n}})\n")
        print(f"{pet.name}: {len(parts)} pieces, {sum(len(p['faces']) for p in parts)} tris, {len(blob)//1024} KB", flush=True)


if __name__ == "__main__":
    main()
