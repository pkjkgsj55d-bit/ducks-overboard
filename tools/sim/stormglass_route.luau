-- Actual Dock + PetService + transit prompt + generated geometry in the strict Roblox mock.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        return nil
    end
    local best=nil
    for _,p in ipairs(root:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
            local x,z=from.X-p.Position.X,from.Z-p.Position.Z
            local top,inside
            if p.Name=="Walkable island" then
                top=p.Position.Y+p.Size.X/2;inside=x*x+z*z<=(p.Size.Y/2)^2
            else
                top=p.Position.Y+p.Size.Y/2;inside=math.abs(x)<=p.Size.X/2 and math.abs(z)<=p.Size.Z/2
            end
            if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
            end
        end
    end
    return best
end
local server,parent={},{}
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"MAIN1 SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
local function new(n)
    local p,r,h=addPlayer(n,844,390,2);Players.PlayerAdded:Fire(p)
    return {p=p,r=r,h=h}
end
-- Isolated imported-profile fixture only. No test branch, injected permit,
-- debug endpoint or wallet seeding exists in any production file.
local Profiles=server.cache.Profiles
local Ledger=server.cache.Ledger
local PetFixture=server.cache.PetService
local X=server.cache.ExpeditionEconomy
local oldLoad=Profiles.load
Profiles.load=function(pl,p)
    oldLoad(pl,p)
    local d=Ledger.read({v=1,total=400,points=495,best=6,seen={},gold={},receipts={}})
    p.total,p.points,p.best=d.total,d.points,d.best
    p.rank=C.rank(p.points)
end
local lawful={physical=400,xp=495,best=6,gold=0,crewPairs=0}
local exp,c,receipt=X.apply(nil,2200,{id="import-prestige",kind="prestige",expectedPrestige=0,confirm=true},lawful)
assert(receipt)
for _,id in ipairs({"outer_permit","breakwater_permit","tempest_permit"}) do
    exp,c,receipt=X.apply(exp,c,{id="import-"..id,kind="buy",key=id},lawful)
    assert(receipt)
end
assert(c==430 and X.read(exp).owned.tempest_permit)
local bad=X.read(exp);bad.owned.tempest_permit=nil
local proof={}
local unavailable={}
local oldEvidence=PetFixture.zoneEvidence
PetFixture.zoneEvidence=function(pl)
    if unavailable[pl] then return nil end
    local e=oldEvidence(pl)
    if not e then return nil end
    local copy=table.clone(e)
    copy.lifetimeCreditedDucks=2200+e.lifetimeCreditedDucks
    copy.expedition=proof[pl]
    return table.freeze(copy)
end
local A,B=new("A"),new("B")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,90 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
local Transit=server.cache.MapExpansionSession
local Jump=server.cache.JumpProgressionService
local Pet=server.cache.PetService
local O=server.cache.OuterRescueRoute
check(Transit.ready() and Jump.ready(),"actual Dock bindings")
local geometry=workspace.MapExpansionPreview
check(geometry:GetAttribute("HazardsWired")==true,"actual live wave flag")
local function prompt(id)
    local m=geometry:FindFirstChild(id)
    for _,d in ipairs(m:GetDescendants()) do if d:IsA("ProximityPrompt") then return d end end
end
local ferry=prompt("main1_ferry")
local back=prompt("outer_ferry_back")
local main2=prompt("main2_gate")
check(ferry.Enabled and back.Enabled,"both ferry prompts")
local function trigger(b,pr)
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(if pr.Parent and pr.Parent.Parent and pr.Parent.Parent.Name=="main2_gate" or pr.Parent and pr.Parent.Parent and pr.Parent.Parent.Name=="storm_return" then .45 else .18)
end
local function walkDirect(b,x,z,feet)
    feet=feet or 6
    for _=1,1500 do
        local p=b.r.Position
        local dx,dz=x-p.X,z-p.Z
        local d=math.sqrt(dx*dx+dz*dz)
        -- Move <=18 studs/sec on the analytic deck.
        local nx=if d>18/30 then p.X+dx/d*18/30 else x
        local nz=if d>18/30 then p.Z+dz/d*18/30 else z
        b.r.CFrame=CFrame.new(nx,feet+3,nz)
        b.r.AssemblyLinearVelocity=Vector3.new((nx-p.X)*30,0,(nz-p.Z)*30)
        step(1/30)
        if math.abs(b.r.Position.X-x)<.05 and math.abs(b.r.Position.Z-z)<.05 then wait(.1);return end
    end
    error("walk never finished: "..x..","..z.." current "..b.r.Position.X..","..b.r.Position.Z)
end
-- When the real central hub is relocated, travel its actual safe spine;
-- never fake a warp across the unwalkable gulf to preserve old assertions.
local function walk(b,x,z,feet)
    if M.hubDistrict and Transit.zone(b.p)=="starter" and b.r.Position.Z< -140 and z> -130 then
        walkDirect(b,0,-192)
        walkDirect(b,-32,-162)
        walkDirect(b,-32,-20)
        walkDirect(b,-8,-20)
    end
    walkDirect(b,x,z,feet)
end
local function walkToMain2(b)
    local goal=nil
    for _,g in ipairs(M.Gates) do if g.id=="main2_gate" then goal=g;break end end
    if math.abs(goal.z)>100 then
        if b.r.Position.Z> -140 then
            walk(b,0,0);walkDirect(b,-8,-20);walkDirect(b,-32,-20);walkDirect(b,-32,-162)
        end
        walkDirect(b,0,-192)
    end
    walkDirect(b,goal.x,goal.z)
end
local function eventCount(b,n)
    local count=0
    for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==n then count+=1 end end
    return count
end
local function giantAfter(delay)
    local t=workspace:GetServerTimeNow()+delay
    local cycle=math.ceil((t-18)/64)
    while cycle%3~=1 do cycle+=1 end
    return 18+64*cycle
end
local function untilTime(t)
    local delta=t-workspace:GetServerTimeNow()
    if delta>0 then wait(delta) end
end
local function credits(b)return petState[b.p.Name].creditedDucks end
local function tokens(b)return petState[b.p.Name].tokens end
local function saved(b)return b.p:GetAttribute("Saved") end
local function score(b)return b.p:GetAttribute("Score") end

local storm=server.cache.StormglassRescueRoute
local returnPrompt=prompt("storm_return")
local function eq(a,b,why) check(a==b,why.." "..tostring(a).." != "..tostring(b)) end
local function here(b) return math.abs(b.r.Position.X-1680)<1 and math.abs(b.r.Position.Z-1200)<1 end
eq(Jump.snapshot(A.p).appliedStage,4,"actual imported stage4 support")
eq(A.h.JumpPower,128,"actual power128")
walkToMain2(A)
trigger(A,main2)
eq(Transit.zone(A.p),"starter","mature actual gate still locked without permit")
eq(A.p:GetAttribute("MapTransitMessage"),"Stormglass needs all 3 earned certificates and prestige 1.","exact truthful lock reason")
-- Wrong zone and forged mirror cannot enter, even with gate-shaped position.
A.p:SetAttribute("MapZone","stormglass")
A.r.CFrame=CFrame.new(1680,9,1228)
trigger(A,returnPrompt)
eq(Transit.zone(A.p),"starter","forged zone ignored")
wait(.6)
check(A.r.Position.X==0,"forged remote warp reset")
A.p:SetAttribute("MapZone","starter")
-- A legal imported permit proof is supplied ONLY by test fixture private getter.
proof[A.p]=X.read(exp)
proof[B.p]=bad
walkToMain2(B);trigger(B,main2)
eq(Transit.zone(B.p),"starter","corrupt imported chain rejected")
walkToMain2(A)
-- Gate requires supported actual pose; even a legitimately earned jump is not entry.
local x,z=A.r.Position.X,A.r.Position.Z
for i=1,5 do local t=i/30;A.r.CFrame=CFrame.new(x,9+128*t-98.1*t*t,z);step(1/30) end
context={player=A.p};main2.Triggered:Fire(A.p);context=nil
eq(Transit.zone(A.p),"starter","airborne gate denied")
for i=6,42 do local t=i/30;A.r.CFrame=CFrame.new(x,9+math.max(0,128*t-98.1*t*t),z);step(1/30) end
wait(.1);trigger(A,main2)
check(Transit.zone(A.p)=="stormglass" and here(A),"actual lawful private transit")
eq(A.h.JumpPower,128,"fresh Stormglass support stage4")
eq(Transit.zone(B.p),"starter","other player tenancy unchanged")
-- No production gate route for players with corrupted proof; valid B can travel too.
proof[B.p]=X.read(exp)
trigger(B,main2)
check(Transit.zone(B.p)=="stormglass" and here(B),"second independent lawful transit")
local aCredits,bCredits=credits(A),credits(B)
local aTokens,bTokens=tokens(A),tokens(B)
local aSaved,bSaved=saved(A),saved(B)
local aXP,bXP=score(A),score(B)
-- Actual local art/presentation for one client in strict mock (no native pixels).
local client=runScript("OuterRescue",{player=A.p})
runScript("Lookout",{player=A.p})
setSize(A.p.PlayerGui.Lookout,844,390)
local function hudText(needle)
    for _,d in ipairs(A.p.PlayerGui.Lookout:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text==needle then return true end
    end
    return false
end
local cam=Instance.new("Camera");cam.CameraType=Enum.CameraType.Custom;cam.CFrame=CFrame.new(1680,20,1200);cam.Parent=workspace
raw[workspace].p.CurrentCamera=cam
local wave=runScript("MapExpansionWaves",{player=A.p})
wait(.3)
check(workspace:FindFirstChild("LocalStormglassRescue") and not workspace:FindFirstChild("LocalOuterRescue"),"only Stormglass local ring")
check(hudText("Stormglass: rescue route"),"actual Stormglass HUD")
check(hudText("0/9 banked - Thunder Observatory"),"actual initial objective")
local localArt=workspace:FindFirstChild("LocalStormglassRescue")
for i=1,3 do local gem=localArt:FindFirstChild("Beacon signal "..i)
    check(gem and not gem.CanCollide and not gem.CanTouch and not gem.CanQuery and gem.Material==Enum.Material.SmoothPlastic,"safe unlit local beacon")
end
check(not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"unwired Stormglass preview hidden")
check(not server.cache.SecretObbySession.canEnter(A.p),"obby cannot borrow remote tenancy")
context={player=A.p};Rep.Dock.PetAction.OnServerEvent:Fire(A.p,"Preview","jackal","Skill");context=nil
check(Pet.zoneEvidence(A.p).skillIdle and petState[A.p.Name].message=="Pet skills are unavailable on this expedition route","truthful actual Stormglass skill error")

-- Thunder Observatory route: real connected north bridge, three physical ducks.
walk(A,1680,1088)
for i=1,3 do local s=storm.Spots[i];walk(A,s.x,s.z) end
eq(A.p:GetAttribute("StormTaken"):sub(1,3),"222","north personal captures")
eq(B.p:GetAttribute("StormTaken"):sub(1,3),"000","other player's picks independent")
check(hudText("Stormglass: bank your flock"),"actual local bank cue")
-- Return gate is outside bank: detour through hub without depositing.
walk(A,1680,1088);walk(A,1680,1150);walk(A,1720,1160);walk(A,1720,1228);walk(A,1680,1228)
trigger(A,returnPrompt)
eq(Transit.zone(A.p),"stormglass","return requires empty flock")
check(string.find(A.p:GetAttribute("MapTransitMessage"),"Bank"),"carry refusal")
eq(credits(A),aCredits,"no currency before bank")
walk(A,1680,1200)
eq(saved(A),aSaved+3,"north physical bank");eq(credits(A),aCredits+3,"actual ordinary credits");eq(tokens(A),aTokens+24,"actual tokens")
check(score(A)>aXP,"actual XP bank")
wait(.2)
eq(A.p:GetAttribute("StormBeacons"),"111000000","actual north bank marks")
eq(B.p:GetAttribute("StormBeacons"),"000000000","no cross-player marks")
check(hudText("3/9 banked - Glass Reef"),"actual next objective")
eq(localArt:FindFirstChild("Beacon signal 1").Material,Enum.Material.Neon,"actual north beacon light")
A.p:SetAttribute("LowFX",true);wait(.2)
eq(localArt:FindFirstChild("Beacon signal 1").Material,Enum.Material.SmoothPlastic,"LowFX static paint")
A.p:SetAttribute("LowFX",false);wait(.2)
eq(saved(B),bSaved,"no cross-player physical payout")
wait(.3);eq(credits(A),aCredits+3,"bank cannot replay")
-- Glass Reef: independent B east bridge and bank.
walk(B,1790,1200)
for i=4,6 do local s=storm.Spots[i];walk(B,s.x,s.z) end
eq(B.p:GetAttribute("StormTaken"):sub(4,6),"222","east captures")
walk(B,1790,1200);walk(B,1680,1200)
eq(B.p:GetAttribute("StormBeacons"),"000111000","B independent east marks")
eq(saved(B),bSaved+3,"east physical bank");eq(credits(B),bCredits+3,"east credits");eq(tokens(B),bTokens+24,"east tokens")
check(score(B)>bXP,"east XP")
eq(credits(A),aCredits+3,"A no B payment")
-- Eclipse Bastion: A west bridge and third route bank.
walk(A,1570,1200)
for i=7,9 do local s=storm.Spots[i];walk(A,s.x,s.z) end
eq(A.p:GetAttribute("StormTaken"):sub(7,9),"222","west captures")
walk(A,1570,1200);walk(A,1680,1200)
eq(A.p:GetAttribute("StormBeacons"),"111000111","A north/west marks only")
eq(saved(A),aSaved+6,"all three routes actual bank works");eq(credits(A),aCredits+6,"A ordinary exact six credits");eq(tokens(A),aTokens+48,"A 48 tokens")
-- Hostile cross-zone teleport, high burst and abyss recover to same citadel.
A.r.CFrame=CFrame.new(0,9,1200);wait(.3)
check(here(A) and Transit.zone(A.p)=="stormglass","forged Outer teleport denied")
A.r.CFrame=CFrame.new(1680,200,1200);wait(.3)
check(here(A) and A.r.Position.Y<11,"height forgery denied")
A.r.CFrame=CFrame.new(1680,-10,1200);wait(.3)
check(here(A) and A.r.Position.Y>8,"abyss recovery")
eq(credits(A),aCredits+6,"hostile movement no payment")
-- Return stays available even if later permit evidence unavailable.
proof[A.p]=nil
walk(A,1680,1228);trigger(A,returnPrompt);wait(.15)
eq(Transit.zone(A.p),"starter","real safe return independent of permit")
eq(A.h.JumpPower,128,"fresh starter stage restored")
check(Transit.zone(B.p)=="stormglass","A return does not affect B")
check(not workspace:FindFirstChild("LocalStormglassRescue"),"return cleans local art")
client.Destroying:Fire();wave.Destroying:Fire()
-- A genuine private authority outage must return safely rather than leaving
-- the player stuck behind a remote gate requiring unavailable profile proof.
proof[A.p]=X.read(exp)
walkToMain2(A);trigger(A,main2)
check(here(A) and Transit.zone(A.p)=="stormglass","allowed re-entry after real permit")
unavailable[A.p]=true
wait(.12)
eq(Transit.zone(A.p),"starter","authority outage fallback")
check(A.r.Position.X==0 and A.r.Position.Z==0,"safe starter recovery")
eq(credits(A),aCredits+6,"profile outage no reward")
unavailable[A.p]=nil
wait(.6)
eq(A.h.JumpPower,128,"fresh support after authority recovery")
-- B respawn while carrying revokes tenancy and discards flock, no payout.
wait(12);walk(B,1790,1200);local s=storm.Spots[4];walk(B,s.x,s.z)
check(#(B.p:GetAttribute("Flock") or "")>0,"holding before reset")
local old=B.p.Character
local m=Instance.new("Model");m.Name="B-new";m.Parent=workspace
local r=Instance.new("Part");r.Name="HumanoidRootPart";r.Size=Vector3.new(2,2,1);r.CFrame=CFrame.new(0,9,0);r.Parent=m
local h=Instance.new("Humanoid");h.Name="Humanoid";raw[h].p.Health=100;raw[h].p.MaxHealth=100;raw[h].p.HipHeight=2;raw[h].p.RigType=Enum.HumanoidRigType.R15;raw[h].p.FloorMaterial=Enum.Material.Air;h.Parent=m
raw[B.p].p.Character=m;B.p.CharacterAdded:Fire(m);B.r=r;B.h=h;wait(.5);old:Destroy()
check(Transit.zone(B.p)=="starter" and #(B.p:GetAttribute("Flock") or "")==0,"reset revoked")
eq(credits(B),bCredits+3,"reset no extra credit")
eq(B.h.JumpPower,128,"fresh support after reset")
print("PASS Stormglass actual gate from lawful imported proof only, no-permit/corrupt/airborne spoof denied, two players three real island routes bank exact +9 physical/+9 credits/+72 tokens, carry return denied, recover/reset/safe return")
