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
    w=generate()
    assert 'StarterRescueExpanse' not in w and 'ExpanseShallows' not in w
    vista=solid(parts(w['GrandRescueCoast']))
    assert len(vista)==1 and vista[0][0].startswith('VistaWalkable_')
    p=vista[0][1]['$properties']
    assert p['CFrame'][:3]==[0,5.5,-164] and p['Size']==[300,1,36]
    forbidden=('RescueCell','RescueTrunk','CoastLink','CornerWalkable','CornerDeck',
               'CornerFoundation','CoastBeacon','BluebellCrystal','HoneyLanternCrown',
               'ExpanseSeabed','VistaSeabed','CoastEntryRibbon')
    rows=[(k,o) for group in w.values() if isinstance(group,dict) for k,o in parts(group)]
    assert not any(k.startswith(forbidden) for k,o in rows), 'retired geometry remains'
    all_support=solid(rows)
    assert len(all_support)==29
    retained=solid(parts(w['MainSpawnHub'])+parts(w['RescueStation'])+
                   parts(w['Poppy'])+parts(w['Honey'])+parts(w['Lilac'])+
                   parts(w['Bluebell'])+parts(w['FerryBypass']))+vista
    cells=[(-200,-100),(-300,58),(-100,-100),(-180,58),(100,-100),(180,58),(200,-100),(300,58)]
    for x,z in cells:
        assert not has_floor(all_support,x,z)
        for dx in range(-50,51,2):
            for dz in range(-50,51,2):
                # The only permissible overlap is independently retained
                # real hub/legacy pier support, never a former field floor.
                assert has_floor(all_support,x+dx,z+dz)==has_floor(retained,x+dx,z+dz)
    for x in range(-150,151):
        for z in (-180,-164,-148):
            assert has_floor(vista,x,z)
    assert not has_floor(vista,151,-164) and not has_floor(vista,-151,-164)
    for z in range(-138,-24):
        assert not has_floor(all_support,23,z) and not has_floor(vista,29,z)
    anchors=[(0,-192),(-32,-162),(-32,-20),(-8,-20),(0,0),(-12,9),
             (-32,9),(-32,45),(-43,45),(-43,116),(-4,116),(-4,101)]
    for a,b in zip(anchors,anchors[1:]):
        steps=max(1,int(hypot(b[0]-a[0],b[1]-a[1])*4)+1)
        for i in range(steps+1):
            t=i/steps
            assert has_floor(all_support,a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t), (a,b,i)
    for x,z in ((106,-182),(106,-202),(-110,-192),(13.6,13.6),(-94,13),(94,13),(-144,-177),(144,-151)):
        assert has_floor(all_support,x,z),(x,z)
    if args.baseline:
        old=runpy.run_path(str(args.baseline))['generate']()
        for gname in ('Poppy','Honey','Lilac','Bluebell','RescueStation','Shallows','HubShallows'):
            assert old[gname]==w[gname],gname
        # Only signs, not the lighthouse body/lantern or MainSpawnHub support.
        for gname in ('Lighthouse','FerryBypass','MainSpawnHub'):
            assert len(parts(old[gname]))==len(parts(w[gname]))
            for (k,a),(q,b) in zip(parts(old[gname]),parts(w[gname])):

                aa,bb=a['$properties'],b['$properties']
                if gname=='MainSpawnHub' and k.startswith(('CompassGem_','GardenLight_','WayfindingLamp_')):
                    assert aa['Material']=='SmoothPlastic' and bb['Material']=='Neon'
                    aa,bb=dict(aa),dict(bb);aa.pop('Material');bb.pop('Material')
                assert k==q and aa==bb,(gname,k)
        assert old['OpenSea']==w['OpenSea']
    print('PASS all eight former Starter fields physically removed; exact 300-stud promenade, legacy piers, hub, portal/egg/obby/ferry anchors and quarter-stud route')
if __name__=='__main__':main()
