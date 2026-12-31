"""Audit authored Lilac beach plaque clearance; geometry only, not native rendering."""
import argparse
from copy import deepcopy
from itertools import product
from math import hypot
from pathlib import Path
import runpy
from world import generate

# The actual linked promenade has halfWidth 8. Enforce a small additional
# clearance on the whole approach, including the beach before its start.
CORRIDOR = (-8, 8, 85, 180)
MIN_SIDE_CLEARANCE = .75


def corners(obj):
    p = obj["$properties"]
    cf, size = p["CFrame"], p["Size"]
    return [tuple(cf[i]+sum(cf[3+i*3+j]*v[j] for j in range(3))
                  for i in range(3))
            for v in product(*[(-s/2,s/2) for s in size])]


def bounds(obj):
    pts = corners(obj)
    return tuple((min(p[i] for p in pts),max(p[i] for p in pts)) for i in range(3))


def sign_keys(g):
    keys = [k for k,o in g.items()
            if k.startswith(("Signpost_","Frame_","Enamel_","RouteTrim_")) or
            (k.startswith("Cap_") and o["$properties"]["CFrame"][1] == 13)]
    assert len(keys) == 7
    assert sum(k.startswith("Signpost_") for k in keys) == 2
    assert sum(k.startswith("Cap_") for k in keys) == 2
    return keys


def intersects_corridor(obj):
    x, _, z = bounds(obj)
    x0,x1,z0,z1 = CORRIDOR
    return min(x[1],x1)>max(x[0],x0) and min(z[1],z1)>max(z[0],z0)


def overlaps(a,b):
    return all(min(x[1],y[1])>max(x[0],y[0]) for x,y in zip(a,b))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--baseline",type=Path)
    args=ap.parse_args()
    authored=generate()
    lilac=authored["Lilac"]
    keys=sign_keys(lilac)
    beach=next(o for k,o in lilac.items() if k.startswith("Beach_"))
    bc=beach["$properties"]["CFrame"]
    assert bc[:3]==[0,5.15,94]
    assert beach["$properties"]["Size"]==[1.7,34,34]
    assert beach["$properties"]["CanCollide"]
    min_x,min_margin=float("inf"),float("inf")
    for k in keys:
        obj=lilac[k]
        p=obj["$properties"]
        assert p["Anchored"] and not any(p[c] for c in ("CanCollide","CanQuery","CanTouch"))
        assert not intersects_corridor(obj)
        b=bounds(obj)
        min_x=min(min_x,b[0][0])
        assert b[0][0]>=CORRIDOR[1]+MIN_SIDE_CLEARANCE
        # Conservative oriented box corners all stay on/over the real beach disc.
        margin=17-max(hypot(x-bc[0],z-bc[2]) for x,y,z in corners(obj))
        min_margin=min(min_margin,margin)
        assert margin>=0,k
        if k.startswith("Signpost_"):
            # Both unchanged-height posts penetrate the actual solid beach top.
            assert abs(b[1][0]-5.8)<1e-5 and b[1][1]>6
        for other,o in lilac.items():
            if other in keys or not isinstance(o,dict) or "$properties" not in o:
                continue
            bb=bounds(o)
            # Normal beach/board overlap below the sign's feet is intended.
            if bb[1][1]<=6.25:
                continue
            assert not overlaps(b,bb),(k,other,"tall-prop overlap")

    frame=next(lilac[k] for k in keys if k.startswith("Frame_"))
    enamel=next(lilac[k] for k in keys if k.startswith("Enamel_"))
    p=enamel["$properties"]
    cf=p["CFrame"]
    # Front (-local Z) points toward approaching players from the center pier.
    fx,fz=-cf[5],-cf[11]
    vx,vz=-cf[0],85-cf[2]
    facing=(fx*vx+fz*vz)/hypot(vx,vz)
    assert facing>.95
    assert frame["$properties"]["Size"]==[10.92,3.3,.56]
    assert p["Size"]==[10.5,2.88,.25]
    assert enamel["Paint"]["$properties"]["Face"]=="Front"
    assert enamel["Paint"]["Word"]["$properties"]["Text"]=="LILAC"

    if args.baseline:
        old=runpy.run_path(str(args.baseline))["generate"]()
        old_lilac=old["Lilac"]
        assert sign_keys(old_lilac)==keys
        intruders=sum(intersects_corridor(old_lilac[k]) for k in keys)
        assert intruders==7,"expected the exact old across-pier sign"
        # Deep equality of the full generated world after restoring only the
        # seven moved CFrames: no hidden geometry, props, text or count changes.
        restored=deepcopy(authored)
        for k in keys:
            restored["Lilac"][k]["$properties"]["CFrame"]=old_lilac[k]["$properties"]["CFrame"]
        assert restored==old
        print("PASS baseline has 7 sign components inside approach; new has 0; all other world data exact")
    print("PASS Lilac sign: 7 parts, minimum corridor clearance %.3f, beach rim clearance %.3f, facing %.3f, no tall-prop overlap" %
          (min_x-CORRIDOR[1],min_margin,facing))


if __name__=="__main__":
    main()
