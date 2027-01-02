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
driver=here/(("sequential_portals" if a.scene in ("multiworld_portal_network","portal_prefetch_integration") else a.scene)+".luau")
d=json.load(open(api))
cls={c['Name']:c for c in d['Classes']}
def q(s): return json.dumps(s)
need="Part Sky SpawnLocation WedgePart Model Folder SpecialMesh BillboardGui TextLabel TextButton Frame ScreenGui UICorner UIScale UIStroke UIPadding UISizeConstraint UIListLayout UIGridLayout UIAspectRatioConstraint ContextActionService ScrollingFrame Sound IntValue RemoteEvent Player PlayerGui Humanoid Workspace Players RunService TweenService UserInputService GuiService Debris AnalyticsService PhysicsService DataStoreService HttpService ReplicatedStorage SurfaceGui Tween UIGradient PointLight Terrain Clouds MeshPart EditableMesh AssetService WorldModel ViewportFrame Camera Highlight ParticleEmitter Attachment Beam Trail ColorCorrectionEffect Lighting EqualizerSoundEffect EditableImage ImageLabel ProximityPrompt ClickDetector WeldConstraint Atmosphere SunRaysEffect".split()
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
    "Weather.client.luau": "WeatherClient",
    "FirstTrail.client.luau": "FirstTrailClient",
    "PierDash.server.luau": "PierDashServer",
    "PierDash.client.luau": "PierDashClient",
    "LanternEcho.server.luau": "LanternEchoServer",
    "LanternEcho.client.luau": "LanternEchoClient",
    "SkyLanterns.client.luau": "SkyLanternsClient",
    "Secrets.server.luau": "SecretsServer",
    "Locals.client.luau": "LocalsClient",
    "Secrets.client.luau": "SecretsClient",
    "FireflyGlade.client.luau": "FireflyGladeClient",
    "FireflyGlade.server.luau": "FireflyGladeServer",
}
for p in pathlib.Path(root,'src').rglob('*.luau'):
    name=script_aliases.get(p.name,p.name.split(".")[0])
    out.append(f'[{q(name)}]=[=====[\n{p.read_text()}]=====],')
out.append('}')
# Actual generated Harbor geometry for visual regression scenes; not a native renderer.
if a.scene in ('spawn_landing','sunny_toy_harbor','arrival_garden_b','meadow_faithful','night_lamps','captains_cove','claude_ponds_visual','claude_whale_visual','frostbell_earned','locals','storage_fence','camera_deck_guard','expedition_style','harbor_plate','loading_screen','beaches_lifecycle','seam_edge_authority','edge_hop_recovery','scaled_native_gap','wave_boundary','dry_jump_recovery','earned_dry_recovery','dry_jump_guards','scenery','living','long_visit','beaches','graphics_review','graphics_comparison','harbor_district_visual','main_spawn_hub','egg_map_art','supply_visual','portal_zone_art','lantern_echo_clearance','main1_rescue_expanse','expanded_starter_geometry','outer_pet_skills','expanded_pet_skills','earned_full_carry_expanse','ferry_bypass','outer_first_rescue','outer_four_player_supply','outer_reverse_seam','outer_earned_full120','near_spawn_ferry','gate_carry_hints','outer_buddy','earned_rewards','firefly_glade','firefly_glade_rewards','passive_pets_current','pet_menu_cursor','pet_client_lifecycle','ambience_lifecycle','cozy_lifecycle','cozy_edge_fish','dry_corner_actual','hazard_stream_mirror','ocean_lifecycle','obby_epoch','long_edge_seabed','ferry_final_approach'):
    def walk(node,owner):
        for name,child in node.items():
            if name.startswith('$') or not isinstance(child,dict): continue
            g=child.get('$properties',{})
            if child.get('$className') in ('Part','WedgePart','SpawnLocation'):
                yield '{'+','.join([q(owner),q(name),q(child['$className']),*('{'+','.join(map(str,g[k]))+'}' for k in ('Size','CFrame','Color')),q(g['Material']),q(g.get('Shape','Block')),str(g['Transparency']),*(str(g.get(k,True)).lower() for k in ('CanCollide','CanQuery','CanTouch','Anchored'))])+'}'
            elif child.get('$className')=='Model': yield from walk(child,name)
    out.append('HARBOR={'+','.join(walk(json.load(open(root/'Harbor.project.json'))['tree'],'Harbor'))+'}')
# The camera lifecycle fixture consumes the exact generated current lighthouse,
# including nested authored labels, rather than recreating plaque dimensions.
if a.scene in ('camera_sign','beacon_lifecycle'):
    tower=json.load(open(root/'Harbor.project.json'))['tree']['Lighthouse']
    nodes=[]
    for name,child in tower.items():
        if not isinstance(child,dict) or child.get('$className') not in ('Part','WedgePart'): continue
        g=child['$properties']
        paint=child.get('Paint',{}).get('Word',{}).get('$properties',{})
        nodes.append('{'+','.join((q(name),q(child['$className']),
            *('{'+','.join(map(str,g[k]))+'}' for k in ('Size','CFrame')),
            str(g['CanCollide']).lower(),str(g['Transparency']),q(paint.get('Text','')),
            '{'+','.join(map(str,g['Color']))+'}',q(g['Material'])))+'}')
    out.append('LIGHTHOUSE={'+','.join(nodes)+'}')
# These historical isolated fixtures deliberately do not construct the real
# map or run map-zone/support authority. Keep their original local egg
# coordinate assumption only here, never in shipped source. Actual moved
# catalog, physical route, hatching and artwork are checked unmodified by
# main_spawn_hub and egg_map_art with the generated real static geometry.
if a.scene in ('eggs','pet_inventory','expedition','two_players','first_trail'):
    out.append("""local a,b,n
a,n=SRC.PetCatalog:gsub("Vector3%.new%(106,9,%-182%)","Vector3.new(8,9,8)");assert(n==1)
b,n=a:gsub("Vector3%.new%(106,9,%-202%)","Vector3.new(-8,9,8)");assert(n==1)
SRC.PetCatalog=b""")
out.append(open(here/'mock.luau').read())
if a.scene == 'obby_epoch': out.append('function methods.GetServerTimeNow() return 1800000000+clock end')
if a.scene == 'harbor_district_visual':
    out.append(open(here/'linked_main1.luau').read())
# A published server with saving switched on. STORE is an in-memory stand-in; no live data store is touched.
if a.scene=='frostbell_earned':
    out.append('function methods.GetServerTimeNow() return (if SEED==2 then 1801440000 else 1798761600)+clock end\nlocal calls=0\nRandom.new=function() return {NextInteger=function(_,a,b) calls+=1;return if calls%2==1 then 9001 elseif SEED==3 then 2000 elseif SEED==4 then 2001 else 10000 end} end')
if a.scene=='storage_fence':
    out.append('''local n SRC.Config,n=SRC.Config:gsub("SaveEnabled%s*=%s*false","SaveEnabled=true") assert(n==1)
game.GameId=123 methods.IsStudio=function() return false end
STORE={} function methods.GetDataStore() return {GetAsync=function(_,k) return STORE[k] end,UpdateAsync=function(_,k,f) STORE[k]=f(STORE[k]) return STORE[k] end} end
local add=addPlayer addPlayer=function(...) local p,r,h=add(...) raw[p].p.UserId=1 return p,r,h end''')
if a.scene in ('spawn_landing','frostbell_earned','storage_fence','expedition_style','seam_edge_authority','edge_hop_recovery','scaled_native_gap','wave_boundary','dry_jump_recovery','earned_dry_recovery','dry_jump_guards','main_spawn_hub','egg_map_art','lantern_echo_clearance','main1_rescue_expanse','outer_pet_skills','expanded_pet_skills','ferry_bypass','outer_first_rescue','outer_four_player_supply','outer_reverse_seam','outer_earned_full120','near_spawn_ferry','gate_carry_hints','outer_buddy','earned_rewards','firefly_glade','firefly_glade_rewards','pet_menu_cursor','pet_client_lifecycle','dry_corner_actual','hazard_stream_mirror','obby_epoch','long_edge_seabed','ferry_final_approach'):
    out.append(open(here/'main_spawn_hub_setup.luau').read())
if a.scene=='multiworld_portal_network': out.append('INTEGRATED_TRAVEL=true')
if a.scene=='portal_prefetch_integration': out.append('PREFETCH_INTEGRATION=true')
if a.scene in ('eclipse_hatch','egg_market','harbor_rail','expedition_style','contextual_weather_rail','modal_theme','main_spawn_hub','passive_hud','passive_pets_current'):
    out.append(open(here/'pet_ui_setup.luau').read())
out.append(open(driver).read())
open(root/'build'/'sim.luau','w').write('\n'.join(out))
sys.exit(subprocess.run(['luau',str(root/'build'/'sim.luau')]).returncode)

