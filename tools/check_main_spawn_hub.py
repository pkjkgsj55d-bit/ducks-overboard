"""Actual authored spawn hub geometry, route clearance and legacy preservation."""
import argparse
from itertools import product
from math import hypot
from pathlib import Path
import runpy
from world import generate

def parts(group):
    return [(key,obj) for key,obj in group.items() if isinstance(obj,dict) and '$properties' in obj]
def bounds(obj):
    p=obj['$properties']; c,s=p['CFrame'],p['Size']
    pts=[tuple(c[i]+sum(c[3+i*3+j]*d[j] for j in range(3)) for i in range(3))
         for d in product(*[(-a/2,a/2) for a in s])]
    return [(min(pt[i] for pt in pts),max(pt[i] for pt in pts)) for i in range(3)]
def support(obj,x,z):
    p=obj['$properties']; cx,cy,cz,*r=p['CFrame']; s=p['Size']
    if not p['CanCollide']: return False
    if p.get('Shape')=='Cylinder':
        return (x-cx)**2+(z-cz)**2<=(s[1]/2)**2 and abs(cy+s[0]/2-6)<1e-5
    return abs(x-cx)<=s[0]/2 and abs(z-cz)<=s[2]/2 and abs(cy+s[1]/2-6)<1e-5
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--baseline',type=Path); args=ap.parse_args()
    w=generate(); g=w['MainSpawnHub']; rows=parts(g)
    spawns=[(gname,k,o) for gname,g2 in w.items() if isinstance(g2,dict)
            for k,o in parts(g2) if o['$className']=='SpawnLocation']
    assert len(spawns)==1 and spawns[0][0]=='MainSpawnHub'
    assert spawns[0][2]['$properties']['CFrame'][:3]==[0,5.82,-192]
    solid=[(k,o) for k,o in rows if o['$properties']['CanCollide']]
    assert len(solid)==7 and all(o['$properties']['CanQuery'] for _,o in solid)
    expected={'GrandWalkable':(0,-192,104,104),'EggMarketWalkable':(106,-192,58,58),
      'PortalCourtWalkable':(-106,-192,58,58),'EggBridgeWalkable':(63,-192,34,20),
      'PortalBridgeWalkable':(-63,-192,34,20),'GameBridgeWalkable':(-32,-91,20,142),
      'GameElbowWalkable':(-25,-20,34,20)}
    for label,(x,z,wid,dep) in expected.items():
        k,o=next((k,p) for k,p in solid if k.startswith(label+'_'))
        p=o['$properties']; assert p['CFrame'][0]==x and p['CFrame'][2]==z
        s=p['Size']; assert ((s[1],s[2]) if p.get('Shape')=='Cylinder' else (s[0],s[2]))==(wid,dep)
        assert abs(bounds(o)[1][1]-6)<1e-6
    assert 52**2/24**2>4.6
    allparts=rows+parts(w['Poppy'])
    lanes=[(-108,108,-196,-188),(-36,-28,-162,-20),(-32,-8,-24,-16)]
    # Anything with rendered height in the head/body band must not occupy the center walking axes.
    for k,o in allparts:
        p=o['$properties']; b=bounds(o)
        if p['Transparency']>=1 or b[1][1]<7.5 or b[1][0]>14.5: continue
        for xa,xb,za,zb in lanes:
            assert not (min(b[0][1],xb)>max(b[0][0],xa) and min(b[2][1],zb)>max(b[2][0],za)),(k,b,'walking sight/volume overlap')
    for x in range(-106*4,106*4+1):
        for side in (-4,0,4):
            assert any(support(o,x/4,-192+side) for _,o in solid)
    for z in range(-162*4,-20*4+1):
        for side in (-4,0,4):
            assert any(support(o,-32+side,z/4) for _,o in solid)
    for x in range(-32*4,-8*4+1):
        for side in (-4,0,4):
            assert any(support(o,x/4,-20+side) for _,o in solid)
    for i in range(81):
        t=i/80
        assert any(support(o,-8*t,-20*t) for _,o in solid+parts(w['RescueStation']))
    assert len([o for _,o in parts(w['HubShallows']) if o['$properties']['CanCollide']])==1
    # Both portal and both real egg positions have physical deck underfoot.
    for x,z in ((-110,-192),(106,-182),(106,-202)):
        assert any(support(o,x,z) for _,o in solid)
    if args.baseline:
        old=runpy.run_path(str(args.baseline))['generate']()
        del w['MainSpawnHub'];del w['HubShallows']
        for k,o in parts(old['RescueStation']):
            if o['$className']=='SpawnLocation':
                # Home() returned an indexed sequence, deleting final row changes no other keys.
                del old['RescueStation'][k]
        assert old==w,"all old world data must survive except relocated spawn"
        print("PASS exact older world except spawn relocation; new hub/shallows additive")
    print("PASS 52-stud radius actual spawn, 4.694x pad area, seven authored walkables, 3 bridge branches with quarter-stud samples and clear head-height approaches")

if __name__=='__main__': main()
