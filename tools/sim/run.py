"""Run real game scripts in a strict fake Roblox. Finds script errors and rule bugs, not looks or feel.

    python tools/sim/run.py two_players            # also: sprint, water, eggs, lighthouse, obby_gate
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
need="Part SpawnLocation WedgePart Model Folder SpecialMesh BillboardGui TextLabel TextButton Frame ScreenGui UICorner UIScale UIStroke ScrollingFrame Sound IntValue RemoteEvent Player PlayerGui Humanoid Workspace Players RunService TweenService UserInputService GuiService Debris AnalyticsService PhysicsService DataStoreService HttpService ReplicatedStorage SurfaceGui Tween UIGradient PointLight Terrain Clouds MeshPart EditableMesh AssetService WorldModel ViewportFrame Camera Highlight ParticleEmitter Attachment Beam Trail ColorCorrectionEffect Lighting EqualizerSoundEffect EditableImage ImageLabel ProximityPrompt WeldConstraint Atmosphere SunRaysEffect".split()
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
script_aliases = {
    "Landscape.server.luau": "LandscapeServer",
    "WorldEvents.server.luau": "WorldEventsServer",
    "WorldEvents.client.luau": "WorldEventsClient",
    "FirstTrail.client.luau": "FirstTrailClient",
    "PierDash.server.luau": "PierDashServer",
    "PierDash.client.luau": "PierDashClient",
    "LanternEcho.server.luau": "LanternEchoServer",
    "LanternEcho.client.luau": "LanternEchoClient",
    "SkyLanterns.client.luau": "SkyLanternsClient",
}
for p in pathlib.Path(root,'src').rglob('*.luau'):
    name=script_aliases.get(p.name,p.name.split(".")[0])
    out.append(f'[{q(name)}]=[=====[\n{p.read_text()}]=====],')
out.append('}')
# Actual generated Harbor geometry for visual regression scenes; not a native renderer.
if a.scene in ('scenery','living','long_visit','beaches','graphics_review','graphics_comparison','harbor_district_visual','portal_zone_art'):
    def walk(node,owner):
        for name,child in node.items():
            if name.startswith('$') or not isinstance(child,dict): continue
            g=child.get('$properties',{})
            if child.get('$className') in ('Part','WedgePart','SpawnLocation'):
                yield '{'+','.join([q(owner),q(name),q(child['$className']),*('{'+','.join(map(str,g[k]))+'}' for k in ('Size','CFrame','Color')),q(g['Material']),q(g.get('Shape','Block')),str(g['Transparency']),*(str(g.get(k,True)).lower() for k in ('CanCollide','CanQuery','CanTouch','Anchored'))])+'}'
            elif child.get('$className')=='Model': yield from walk(child,name)
    out.append('HARBOR={'+','.join(walk(json.load(open(root/'Harbor.project.json'))['tree'],'Harbor'))+'}')
out.append(open(here/'mock.luau').read())
if a.scene == 'harbor_district_visual':
    out.append(open(here/'linked_main1.luau').read())
out.append(open(driver).read())
open(root/'build'/'sim.luau','w').write('\n'.join(out))
sys.exit(subprocess.run(['luau',str(root/'build'/'sim.luau')]).returncode)
