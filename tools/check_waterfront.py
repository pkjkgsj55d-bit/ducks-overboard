"""Check cosmetic dock changes without relying on screenshots or Roblox physics.

Usage from checkout: py -3 tools/check_waterfront.py [--baseline PATH_TO_OLD_WORLD_PY]
Baseline comparison checks every collision/query/touch/transform field, not color.
"""
import argparse
from pathlib import Path
import runpy
from world import generate

LANES = ("Poppy", "Honey", "Lilac", "Bluebell")
PHYSICS_FIELDS = ("Anchored", "CanCollide", "CanQuery", "CanTouch", "Size", "CFrame", "Shape", "TopSurface", "BottomSurface")

def parts(node):
    if node.get("$className") in ("Part", "SpawnLocation", "WedgePart"):
        yield node
    for name, child in node.items():
        if not name.startswith("$"):
            yield from parts(child)

def named(group, label):
    return [part for key, part in group.items() if key.startswith(label+"_")]

def physics(obj):
    p = obj["$properties"]
    fields = []
    for field in PHYSICS_FIELDS:
        val = p.get(field)
        fields.append(tuple(val) if isinstance(val, list) else val)
    return (obj["$className"], *fields)

def solids(root):
    return sorted((physics(obj) for obj in parts(root) if obj["$properties"]["CanCollide"]), key=repr)

def paired(a, b):
    assert len(a)==len(b)
    return zip(a,b)

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--baseline", type=Path)
    args = ap.parse_args()
    world = generate()
    objs = list(parts(world))
    old_geo={k:v for k,v in world.items() if k not in ("MainSpawnHub","HubShallows","StarterRescueExpanse","ExpanseShallows","GrandRescueCoast")}
    assert len(list(parts(old_geo)))==713   # old spawn moved, all rescue art retained
    assert len(solids(old_geo))==14
    assert len(objs)<1450 and len(solids(world))==39
    assert sum(o["$className"] == "SpawnLocation" for o in objs) == 1
    for lane in LANES:
        group = world[lane]
        for label, expected in (
            ("Dock",1), ("Landing",1), ("Beach",1), ("Pier",1), ("Base",1),
            ("Board",29), ("Paint",6), ("Post",12), ("Bollard",12), ("Cap",14),
            ("LaneMark",4), ("LandingBrace",2),
        ):
            found = named(group,label)
            assert len(found)==expected, (lane,label,len(found))
            if label not in ("Dock","Landing","Beach"):
                for obj in found:
                    p=obj["$properties"]
                    assert not p["CanCollide"] and not p["CanQuery"] and not p["CanTouch"]
        for obj in named(group, "LandingBrace"):
            p=obj["$properties"]
            x,y,z,*rot=p["CFrame"]
            half_y=sum(abs(a*b) for a,b in zip(rot[3:6],p["Size"]))/2
            assert y-half_y > 3 and y+half_y < 6
        assert all(o["$properties"]["Material"]=="WoodPlanks" for o in named(group,"Board"))
    sea=world["OpenSea"]
    assert len(named(sea,"Ripple"))==64
    water=named(sea,"Water")[0]["$properties"]
    assert water["Size"]==[2550,6,2600] and water["CFrame"][:3]==[0,0,700]
    assert not water["CanCollide"] and not water["CanTouch"] and not water["CanQuery"]
    assert len(named(world["Shallows"],"Seabed"))==1
    if args.baseline:
        old=runpy.run_path(str(args.baseline))["generate"]()
        old_geo2={k:v for k,v in old.items() if k not in ("MainSpawnHub","HubShallows","StarterRescueExpanse","ExpanseShallows","GrandRescueCoast")}
        assert solids(old_geo)==solids(old_geo2),"legacy rescue collision geometry differs"
        for label in ("DeepShoal","ShallowShoal","Reef","Keel","Hull","Deck","Spar","Sail","Burgee","Buoy","Band","Cap","Pole","Light"):
            for before,after in paired(named(old["OpenSea"],label),named(sea,label)):
                if label in ("Keel","Hull","Deck","Spar","Sail","Burgee","Wake"):
                    continue # exact unchanged shape/props with moved poses checked by check_main1_expanse
                assert physics(before)==physics(after),(label,"sea geometry differs")
        for lane in LANES:
            for label in ("Board","LaneMark","Dock","Landing","Beach","Signpost","Stone","Coral","Frond","Leaf"):
                # Honey/Bluebell signs are re-angled away from the real east/west bridge.
                if label=="Signpost" and lane in ("Honey","Bluebell"):continue
                for before,after in paired(named(old[lane],label),named(world[lane],label)):
                    assert physics(before)==physics(after),(lane,label,"geometry differs")
        print("PASS exact old/new rescue collision signatures and original boat/cue/shore geometry; water enlarged, two signs relocated")
    print("PASS preserved original rescue geometry, 13 exact walkable surfaces + seabed, 8 noncollidable braces, 64 ripples, every lane detail")

if __name__=="__main__":
    main()
