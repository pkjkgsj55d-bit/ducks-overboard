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
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_pets as B

AXES = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
SIZE = {"leviathan": .52, "jackal": .56, "moth": .56, "hydra": .54}   # studs per authored unit
RATE = {"Idle": 10, "Move": 24, "Hatch": 15, "Skill": 24}
# Roblox material, reflectance
LOOK = {"Star": ("Neon", 0), "Core": ("Neon", 0), "Red": ("Neon", 0), "Furnace": ("Neon", 0), "Cyan": ("Neon", 0),
        "Magenta": ("Neon", 0), "Acid": ("Neon", 0), "Chrome": ("Metal", .28), "Brass": ("Metal", .12), "Lead": ("Metal", 0),
        "Plate": ("Metal", .08), "Armor": ("Metal", .08), "Obsidian": ("Glass", .1), "Shell": ("Metal", 0), "Velvet": ("Fabric", 0)}
UNIT = 1000        # stored positions are thousandths of a stud


def pieces(pet, scale):
    out = []
    for ob in pet.meshes:
        me = ob.data
        key = ob.name.split("_", 1)[1]
        names = [g.name for g in ob.vertex_groups]
        weights = [{names[g.group]: g.weight for g in v.groups} for v in me.vertices]
        me.calc_loop_triangles()
        by_bone = {}
        for t in me.loop_triangles:
            total = {}
            for i in t.vertices:
                for n, w in weights[i].items(): total[n] = total.get(n, 0)+w/3
            top = max(total, key=total.get)
            for n, w in total.items():
                if n == top or w >= .22: by_bone.setdefault(n, []).append(t)
        for bone, tris in by_bone.items():
            index, pos, nor, faces = {}, [], [], []
            for t in tris:
                f = []
                for vi, li in zip(t.vertices, t.loops):
                    n = AXES @ Vector(me.corner_normals[li].vector)
                    q = tuple(round(c*127) for c in n)
                    k = (vi, q)
                    if k not in index:
                        index[k] = len(pos)
                        pos.append((AXES @ me.vertices[vi].co)*scale); nor.append(q)
                    f.append(index[k])
                faces.append(f)
            lo = Vector([min(p[i] for p in pos) for i in range(3)])
            hi = Vector([max(p[i] for p in pos) for i in range(3)])
            c = (lo+hi)/2     # center every piece so its pivot is unambiguous
            out.append(dict(bone=bone, mat=key, center=c, size=hi-lo, pos=[p-c for p in pos], nor=nor, faces=faces))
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
    for key, make in B.PETS.items():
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
            lines.append(f' {k}={{color="{colors[k]}",material="{m}",reflect={r}}},')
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
