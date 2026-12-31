"""Rebuild the harbor, verify invariants, write a local Roblox Studio place."""
import json
from pathlib import Path
import os, subprocess
from world import generate

os.chdir(Path(__file__).resolve().parents[1])
def parts(node):
    if node.get('$className') in ('Part','SpawnLocation','WedgePart'):
        yield node
    for name,child in node.items():
        if not name.startswith('$'):
            yield from parts(child)

def main():
    harbor=generate()
    objs=list(parts(harbor))
    assert len(objs)<1000
    assert sum(obj['$className']=='SpawnLocation' for obj in objs)==1
    solids=[]
    for obj in objs:
        p=obj['$properties']
        assert p['Anchored'] and min(p['Size'])>0
        if p['CanCollide']:
            solids.append(p)
            x,y,z,*rot=p['CFrame']
            top=y+sum(abs(a*b) for a,b in zip(rot[3:6],p['Size']))/2
            assert abs(top-(1.6 if p['Size'][0]==300 else 6))<.01, (x,top,z)
    assert len(solids)==22     # 13 original + seven hub walkable, two seabeds
    Path('Harbor.project.json').write_text(json.dumps({'name':'Harbor','tree':harbor},separators=(',',':'))+'\n')
    print(f'Harbor verified • {len(objs)} parts, {len(solids)-2} walkable, 2 seabeds',flush=True)
    Path('build').mkdir(exist_ok=True)
    subprocess.run(['rojo','build','default.project.json','-o','build/DucksOverboard.rbxl'],check=True)
if __name__=='__main__':
    main()
