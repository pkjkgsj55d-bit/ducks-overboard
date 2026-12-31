"""Source-generated geometry proof. New actual supports, only side-sign/water
changes to old static geometry, and full central guide routes remain dry."""
import argparse, runpy
from pathlib import Path
from math import hypot
from world import generate
from check_main_spawn_hub import bounds,parts
def solid(rows):
    return [(k,p) for k,p in rows if p['$properties']['CanCollide']]
def has_floor(rows,x,z):
    for _,obj in rows:
        p=obj['$properties'];cx,cy,cz,*r=p['CFrame'];sx,sy,sz=p['Size']
        top=cy+(abs(r[3])*sx+abs(r[4])*sy+abs(r[5])*sz)/2
        if abs(top-6)>1e-4:continue
        if p.get('Shape')=='Cylinder':
            if hypot(x-cx,z-cz)<=sy/2+1e-5:return True
        else:
            dx,dz=x-cx,z-cz
            if abs(dx*r[0]+dz*r[6])<=sx/2+1e-5 and abs(dx*r[2]+dz*r[8])<=sz/2+1e-5:return True
    return False
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--baseline',type=Path);args=ap.parse_args()
    w=generate();g=w['StarterRescueExpanse'];rows=parts(g)
    supports=solid(rows)
    assert len(supports)==10
    cells=[(x,z) for x in (-300,-180,180,300) for z in (-58,58)]
    for i,(x,z) in enumerate(cells,1):
        k,o=next((k,o) for k,o in supports if k.startswith('RescueCell%dWalkable_'%i))
        p=o['$properties']
        assert p['CFrame'][:3]==[x,5.5,z] and p['Size']==[100,1,100]
        assert p['CanQuery']
        for dx in range(-50,51,2):
            for dz in range(-50,51,2):
                assert has_floor(supports,x+dx,z+dz)
    legacy=solid(parts(w['RescueStation'])+parts(w['Honey'])+parts(w['Bluebell']))
    for sign in (-1,1):
        k,o=next((k,o) for k,o in supports if k.startswith('RescueTrunkWalkable_') and o['$properties']['CFrame'][0]==sign*227)
        assert o['$properties']['Size']==[246,1,24]
        for x4 in range(0,350*4+1):
            for z in (-5.5,0,5.5):
                # Original narrow middle/side approaches share the same exact floor.
                assert has_floor(legacy+supports,sign*x4/4,z),(x4,z)
        for x in (sign*180,sign*300):
            for z4 in range(-58*4,58*4+1):
                for dx in (-4,0,4):
                    assert has_floor(supports,x+dx,z4/4)
    # New bank core/rim positions must be visible where actual authority pays.
    for i,(x,z) in enumerate(cells,1):
        a,b=[next(o for k,o in rows if k.startswith('RescueCell%d%s_'%(i,name))) for name in ('BankRim','BankCore')]
        assert a['$properties']['CFrame'][:3]==[x,6.16,z] and a['$properties']['Size'][1:]==[36,36]
        assert b['$properties']['CFrame'][0::2][:2]==[x,z]
    # Both moved signs have no visible part intersecting the new trunk's
    # human body/head corridor, while keeping each sign intact.
    for lane,sign in (('Honey',1),('Bluebell',-1)):
        oldbeach=w[lane]
        keys=[k for k,_ in parts(oldbeach) if k.startswith(('Signpost_','Frame_','Enamel_','RouteTrim_'))]
        assert len(keys)==5
        for k in keys:
            b=bounds(oldbeach[k])
            assert not (min(b[0][1],max(sign*104,sign*350))>max(b[0][0],min(sign*104,sign*350)) and min(b[2][1],8)>max(b[2][0],-8)),(lane,k,b)
    if args.baseline:
        old=runpy.run_path(str(args.baseline))['generate']()
        assert set(w)-set(old)=={'StarterRescueExpanse','ExpanseShallows'}
        delta=[]
        for gname in old:
            if gname.startswith('$'):continue
            assert set(old[gname])==set(w[gname]),gname
            for k,p in parts(old[gname]):
                if p!=w[gname][k]:
                    assert (gname=='OpenSea' and k.startswith('Water_')) or (gname in ('Honey','Bluebell') and k.startswith(('Signpost_','Cap_','Frame_','Enamel_','RouteTrim_'))),(gname,k)
                    # Same exact size, collision, material, color, etc except
                    # water extents or sign pose; no legacy deck geometry edits.
                    a={**p['$properties']};b={**w[gname][k]['$properties']}
                    for prop in ('CFrame','Size') if gname=='OpenSea' else ('CFrame',):
                        a.pop(prop);b.pop(prop)
                    assert a==b,(gname,k)
                    delta.append((gname,k))
        assert len(delta)==15,delta
        print('PASS old exact static geometry except expanded water and 7+7 side-sign poses; all docks/other old parts unchanged')
    print('PASS 8x100x100 actual starter supports, 2x246x24 physical bridge trunks, full quarter-stud paths + bank rim and moved sign clearance')
if __name__=='__main__':main()
