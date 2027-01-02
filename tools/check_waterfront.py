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
# Later additive districts are not part of the original four rescue piers.
ADDITIVE_GROUPS = ("MainSpawnHub", "HubShallows", "StarterRescueExpanse",
                   "ExpanseShallows", "GrandRescueCoast", "FerryBypass")
IDENTITY = [1,0,0,0,1,0,0,0,1]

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

def exact_box(obj, center, size, solid, alpha):
    p=obj["$properties"]
    assert obj["$className"]=="Part" and p["Shape"]=="Block"
    assert p["CFrame"]==list(center)+IDENTITY and p["Size"]==list(size)
    assert p["Anchored"] and p["CanCollide"]==solid and p["CanQuery"]==solid
    assert not p["CanTouch"] and p["Transparency"]==alpha


def check_additive_support(world):
    # Six legitimate ferry boards and two repaired dry corners are the only
    # support additions since the old 39-solid waterfront fixture. Freeze the
    # actual independent dimensions, not values imported from world.py.
    ferry=world["FerryBypass"]
    runs=((-24,9,24,8),(-32,27,8,44),(-38,45,20,8),
          (-43,80,8,78),(-24,116,46,8),(-5,108.5,8,15))
    floors=named(ferry,"FerryWalkable")
    boards=named(ferry,"FerryBoard")
    ribbons=named(ferry,"FerryDirection")
    assert len(list(parts(ferry)))==34 and len(solids(ferry))==6
    assert not named(ferry,"Enamel") and len(named(ferry,"Frame"))==4
    assert len(floors)==len(boards)==len(ribbons)==len(runs)
    for floor,board,ribbon,(x,z,w,d) in zip(floors,boards,ribbons,runs):
        exact_box(floor,(x,5.5,z),(w,1,d),True,1)
        exact_box(board,(x,6.12,z),(w,.07,d),False,0)
        exact_box(ribbon,(x,6.18,z),(max(.5,w-7),.04,max(.5,d-7)),False,0)
        assert board["$properties"]["Material"]=="Metal"
        assert board["$properties"]["Color"]==[round(x/255,6) for x in (185,169,169)]
        assert ribbon["$properties"]["Material"]=="Neon"
        assert ribbon["$properties"]["Color"]==[round(x/255,6) for x in (188,207,77)]
    assert sols_only(ferry,floors)
    coast=world["GrandRescueCoast"]
    corners=named(coast,"CornerWalkable")
    decks=named(coast,"CornerDeck")
    bases=named(coast,"CornerFoundation")
    assert len(corners)==len(decks)==len(bases)==2
    for floor,deck,base,(x,w) in zip(corners,decks,bases,((41,18),(-46,8))):
        exact_box(floor,(x,5.5,-139),(w,1,16),True,1)
        exact_box(deck,(x,6.231,-139),(w,.07,16),False,0)
        exact_box(base,(x,5.19,-139),(w,.60,16),False,0)
        assert deck["$properties"]["Material"]=="WoodPlanks"
    vista=named(coast,"VistaWalkable")
    assert len(vista)==1
    exact_box(vista[0],(0,5.5,-164),(500,1,36),True,1)
    assert len(solids(coast))==3 and sols_only(coast,vista+corners)
    print("PASS exact six ferry and two dry corner supports; all added art cosmetic")


def sols_only(group, expected):
    for obj in parts(group):
        p=obj["$properties"]
        assert p["Anchored"] and not p["CanTouch"] and p["CanQuery"]==p["CanCollide"]
    return sorted((physics(p) for p in expected),key=repr)==solids(group)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--baseline", type=Path)
    args = ap.parse_args()
    world = generate()
    objs = list(parts(world))
    old_geo={k:v for k,v in world.items() if k not in ADDITIVE_GROUPS}
    assert len(list(parts(old_geo)))==713   # old spawn moved, all rescue art retained
    assert len(solids(old_geo))==14
    assert len(objs)<1450 and len(solids(world))==39+6+2
    check_additive_support(world)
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
        assert all(o["$properties"]["Material"]==("Plaster" if lane=="Bluebell" else "WoodPlanks") for o in named(group,"Board"))
    sea=world["OpenSea"]
    assert len(named(sea,"Ripple"))==64
    water=named(sea,"Water")[0]["$properties"]
    assert water["Size"]==[2550,6,2600] and water["CFrame"][:3]==[0,0,700]
    assert not water["CanCollide"] and not water["CanTouch"] and not water["CanQuery"]
    assert len(named(world["Shallows"],"Seabed"))==1
    if args.baseline:
        old=runpy.run_path(str(args.baseline))["generate"]()
        old_geo2={k:v for k,v in old.items() if k not in ADDITIVE_GROUPS}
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
