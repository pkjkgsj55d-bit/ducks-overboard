"""Run real game scripts in a strict fake Roblox. Finds script errors and rule bugs, not looks or feel.

    python tools/sim/run.py two_players            # also: sprint, water, eggs, lighthouse, scenery, center_light, obby_gate, pet_models, living, slow_join, long_visit, lantern_echo, pier_dash, first_trail
    python tools/sim/run.py two_players --seed 3 --seconds 60

Needs the luau command on PATH. Downloads Roblox's public API listing once to build/api.json.
"""
import argparse,json,pathlib,subprocess,sys,urllib.request
here=pathlib.Path(__file__).resolve().parent
root=here.parents[1]
a=argparse.ArgumentParser(); a.add_argument('scene'); a.add_argument('--seed',default='1'); a.add_argument('--seconds',default='60'); a=a.parse_args()
api=root/'build'/'api.json'; api.parent.mkdir(exist_ok=True)
if not api.exists():
    urllib.request.urlretrieve('https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json',api)
driver=here/(a.scene+".luau")
d=json.load(open(api))
cls={c['Name']:c for c in d['Classes']}
def q(s): return json.dumps(s)
need="Part SpawnLocation WedgePart Model Folder SpecialMesh BillboardGui TextLabel TextButton Frame ScreenGui UICorner UIScale UIStroke ScrollingFrame Sound IntValue RemoteEvent Player PlayerGui Humanoid Workspace Players RunService TweenService UserInputService GuiService Debris AnalyticsService PhysicsService DataStoreService HttpService ReplicatedStorage SurfaceGui Tween UIGradient PointLight Terrain Clouds MeshPart EditableMesh AssetService WorldModel ViewportFrame Camera Highlight ParticleEmitter Attachment Beam Trail ColorCorrectionEffect Lighting EqualizerSoundEffect EditableImage ImageLabel Atmosphere SunRaysEffect ProximityPrompt".split()
out=[f'SEED={a.seed} LIMIT={a.seconds} SHOTS=false TOUCH=false HIP=2','API={']
for n in need:
    props,ev,fn={}, [], []
    c=n
    while c in cls:
        for m in cls[c]['Members']:
            t=m.get('Tags',[])
            if m['MemberType']=='Property':
                props.setdefault(m['Name'],(m['ValueType']['Name'],m['ValueType']['Category'],'ReadOnly' in t,'Deprecated' in t,m['Security']['Write'] if isinstance(m['Security'],dict) else m['Security']))
            elif m['MemberType']=='Event': ev.append(m['Name'])
            elif m['MemberType']=='Function': fn.append(m['Name'])
        c=cls[c]['Superclass']
    anc=[];c=n
    while c in cls: anc.append(c); c=cls[c]['Superclass']
    out.append(f'[{q(n)}]={{props={{'+','.join(f'[{q(k)}]={{{q(v[0])},{q(v[1])},{str(v[2]).lower()},{q(v[4])}}}' for k,v in props.items())+'},events={'+','.join(f'[{q(e)}]=true' for e in ev)+'},fns={'+','.join(f'[{q(e)}]=true' for e in fn)+'},is={'+','.join(f'[{q(e)}]=true' for e in anc)+'}},')
out.append('}')
out.append('ENUMS={'+','.join(f'[{q(e["Name"])}]={{'+','.join(f'[{q(i["Name"])}]=true' for i in e['Items'])+'}' for e in d['Enums'])+'}')
out.append('SRC={')
import pathlib
files=sorted(pathlib.Path(root,'src').rglob('*.luau'))
modules={p.stem for p in files if p.name.count('.')==1}
for p in files:
    # A script that shares its module's name is listed as NameServer or NameClient, so neither hides the other.
    name,*kind=p.name.split('.')[:-1]
    if kind and name in modules: name+=kind[0].title()
    out.append(f'[{q(name)}]=[=====[\n{p.read_text()}]=====],')
out.append('}')
# The built harbor, for scenes that need real parts: {model, name, class, size, cframe, color, material, shape, transparency}
if a.scene in ('scenery','living','slow_join','long_visit'):
    def walk(node,owner):
        for name,child in node.items():
            if name.startswith('$') or not isinstance(child,dict): continue
            g=child.get('$properties',{})
            if child.get('$className') in ('Part','WedgePart','SpawnLocation'):
                yield '{'+','.join([q(owner),q(name),q(child['$className']),*('{'+','.join(map(str,g[k]))+'}' for k in ('Size','CFrame','Color')),q(g['Material']),q(g.get('Shape','Block')),str(g['Transparency'])])+'}'
            elif child.get('$className')=='Model': yield from walk(child,name)
    out.append('HARBOR={'+','.join(walk(json.load(open(root/'Harbor.project.json'))['tree'],'Harbor'))+'}')
out.append(open(here/'mock.luau').read())
# The map has normally finished loading. slow_join turns this off.
out.append('if not game.IsLoaded then MAPREADY=true game.IsLoaded=function() return MAPREADY end game.Loaded={Wait=function() while not MAPREADY do task.wait() end end} end')
out.append(open(driver).read())
open(root/'build'/'sim.luau','w').write('\n'.join(out))
sys.exit(subprocess.run(['luau',str(root/'build'/'sim.luau')]).returncode)
