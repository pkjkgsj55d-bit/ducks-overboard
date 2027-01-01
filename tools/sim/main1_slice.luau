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
local A,B=new("A"),new("B")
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
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.18)
end
local function walk(b,x,z,feet)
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
-- First: spoofed zone/remote prompt or forged direct destination cannot travel.
A.p:SetAttribute("MapZone","outer")
trigger(A,back)
check(Transit.zone(A.p)=="starter","forged zone ignored")
A.r.CFrame=CFrame.new(-5,9,101);trigger(A,ferry)
check(Transit.zone(A.p)=="starter" and A.r.Position.Z<50,"last accepted motion must match")
wait(.6)
-- Approach outer ferry avoiding pickups and time base waves. Try safe calm intervals.
local function getFerry(b)
    for try=1,12 do
        -- Begin just before long calm; if wave interrupts walking then reset path.
        if b.r.Position.Z<20 then
            walk(b,-5,0);walk(b,-5,101)
        end
        trigger(b,ferry)
        if Transit.zone(b.p)=="outer" then return end
        print("ferry attempt",try,b.p:GetAttribute("MapTransitMessage"),b.p:GetAttribute("Flock"),b.r.Position.X,b.r.Position.Z)
        if #(b.p:GetAttribute("Flock") or "")>0 then walk(b,-5,0);walk(b,0,0) end
        wait(3)
    end
    error("failed to enter ferry")
end
-- To avoid wave timing nondeterminism, this is a real legal walk during the south lane's initial calm.
getFerry(A)
check(Transit.zone(A.p)=="outer" and math.abs(A.r.Position.Z-420)<1,"actual ferry moved A")
check(Transit.zone(B.p)=="starter","B tenancy unchanged")
check(Jump.snapshot(A.p).appliedStage==1 and A.h.JumpPower==58,"initial outer jump")
-- Actual local presentation, not rendered pixels.
local client=runScript("OuterRescue",{player=A.p})
runScript("Lookout",{player=A.p})
setSize(A.p.PlayerGui.Lookout,844,390)
local function hudText(needle)
    for _,d in ipairs(A.p.PlayerGui.Lookout:GetDescendants()) do
        if d:IsA("TextLabel") and d.Text==needle then return true end
    end
    return false
end
wait(.2)
check(workspace:FindFirstChild("LocalOuterRescue")~=nil,"outer bank display created")
check(hudText("Outer Harbor: rescue route") and hudText("Three calm routes; south challenge"),"outer zone HUD not starter forecast")
local baseline,baseXP,baseCredits,baseTokens=saved(A),score(A),credits(A),tokens(A)
-- Stage1 actually walks into the south challenge, picks a physical duck during
-- calm time, then a real giant crest hits the stationary avatar. Recovery pays zero.
local waveBefore=eventCount(A,"Wave")
local giant=giantAfter(14)
untilTime(giant-10)
walk(A,0,518)
local south=O.Spots[7]
walk(A,south.x,south.z)
check(#(A.p:GetAttribute("Flock") or "")>0,"beginner got south duck")
untilTime(giant+6.5)
check(hudText("DODGE: giant wave"),"truthful stage1 giant cue")
A.p:SetAttribute("JumpAppliedPower",160)
A.h.JumpPower=160
wait(.13)
check(A.h.JumpPower==58 and A.p:GetAttribute("JumpAppliedPower")==58,"forged power ignored")
untilTime(giant+9)
check(eventCount(A,"Wave")==waveBefore+1 and math.abs(A.r.Position.Z-420)<1,"actual giant low contact causes recovery")
check(saved(A)==baseline and score(A)==baseXP and credits(A)==baseCredits and tokens(A)==baseTokens and #(A.p:GetAttribute("Flock") or "")==0,"wave loss cannot mint")
check(Transit.zone(B.p)=="starter" and saved(B)==0,"other player unaffected by wave")

-- Independent second player cannot invoke remote return from starter.
trigger(B,back);check(Transit.zone(B.p)=="starter","B cannot use remote return")
-- Exact actual first route north: center bridge, then route spots; safe dry walk.
walk(A,0,322)
for i=1,3 do local s=O.Spots[i];walk(A,s.x,s.z) end
check(A.p:GetAttribute("OuterTaken"):sub(1,3)=="222","outer captures personal")
check(hudText("Outer Harbor: bank your flock"),"outer bank cue")
check(B.p:GetAttribute("OuterTaken"):sub(1,3)=="000","B personal picks isolated")
walk(A,0,322);walk(A,0,380);walk(A,-22,420)
trigger(A,back)
check(Transit.zone(A.p)=="outer" and saved(A)==baseline and A.p:GetAttribute("MapTransitMessage")=="Bank your flock before travelling.","carried flock cannot use return")
walk(A,0,420)
check(saved(A)==baseline+3 and score(A)>baseXP and credits(A)==baseCredits+3 and tokens(A)>baseTokens,"actual bank awards")
local c=credits(A)
wait(1);check(credits(A)==c,"bank cannot replay")
-- Skill authority denies a forged mirror even with valid local positions.
A.p:SetAttribute("MapZone","starter")
context={player=A.p};Rep.Dock.PetAction.OnServerEvent:Fire(A.p,"Preview","jackal","Skill");context=nil
check(Pet.zoneEvidence(A.p).skillIdle,"outer skills unavailable via private zone")
check(petState[A.p.Name].message=="Pet skills are unavailable on this expedition route","truthful actual Outer skill error")
-- Hostile teleport out of the authorized zone returns to hub without reward.
A.r.CFrame=CFrame.new(0,9,0);wait(.3)
check(Transit.zone(A.p)=="outer" and math.abs(A.r.Position.Z-420)<1 and credits(A)==c,"outer hostile teleport recovery")
-- Bad vertical burst likewise no reward.
A.r.CFrame=CFrame.new(0,100,420);wait(.3)
check(math.abs(A.r.Position.Y-9.18)<.5 and credits(A)==c,"vertical rejection")
A.r.CFrame=CFrame.new(0,-10,420);wait(.3)
check(math.abs(A.r.Position.Y-9.18)<.5 and credits(A)==c,"fall recovery")
walk(A,-22,420);trigger(A,back)
check(Transit.zone(A.p)=="starter" and A.r.Position.Z<1 and A.h.JumpPower==58,"actual return and baseline")
trigger(A,main2);check(Transit.zone(A.p)=="starter","Main2 remains locked")
check(saved(B)==0 and credits(B)==0,"unrelated player not awarded")
wait(.3)
check(not workspace:FindFirstChild("LocalOuterRescue"),"local map display cleaned on return")
client.Destroying:Fire()
-- Second player independently traverses ferry and east island.
getFerry(B)
check(Transit.zone(B.p)=="outer" and Transit.zone(A.p)=="starter","second tenancy independent")
local bs,bc=saved(B),credits(B)
walk(B,98,420)
for i=4,6 do local s=O.Spots[i];walk(B,s.x,s.z) end
check(B.p:GetAttribute("OuterTaken"):sub(4,6)=="222","second player island captures")
walk(B,98,420);walk(B,0,420)
check(saved(B)==bs+3 and credits(B)==bc+3 and saved(A)==baseline+3 and credits(A)==c,"second bank isolated")
-- Reset while carrying: starter spawn and revoked session, no paid credit.
wait(12);walk(B,98,420);local s=O.Spots[4];walk(B,s.x,s.z)
check(#(B.p:GetAttribute("Flock") or "")>0,"B holding before reset")
local old=B.p.Character
local m=Instance.new("Model");m.Name="B-new";m.Parent=workspace
local r=Instance.new("Part");r.Name="HumanoidRootPart";r.Size=Vector3.new(2,2,1);r.CFrame=CFrame.new(0,9,0);r.Parent=m
local h=Instance.new("Humanoid");h.Name="Humanoid";raw[h].p.Health=100;raw[h].p.MaxHealth=100;raw[h].p.HipHeight=2;raw[h].p.RigType=Enum.HumanoidRigType.R15;raw[h].p.FloorMaterial=Enum.Material.Air;h.Parent=m
raw[B.p].p.Character=m;B.p.CharacterAdded:Fire(m);B.r=r;B.h=h;wait(.5)
check(Transit.zone(B.p)=="starter" and credits(B)==bc+3 and #(B.p:GetAttribute("Flock") or "")==0,"respawn revokes outer tenancy/release")
old:Destroy()
check(not server.cache.SecretObbySession.shouldSuspendHarbor(A.p),"no obby bypass")

-- Same bound map server, actual secret course still completes exactly once.
local course=workspace:FindFirstChild("SecretTideSteps")
local entry
for _,d in ipairs(course:GetDescendants()) do if d:IsA("ProximityPrompt") and d.ActionText=="Investigate" then entry=d end end
local Ob=server.cache.SecretObby
local xp0,saved0,tok0,credit0=score(A),saved(A),tokens(A),credits(A)
walk(A,13.6,13.6);trigger(A,entry)
check(A.p:GetAttribute("SecretObbyActive")==true and A.r.Position.X>700,"bound map server supports actual obby")
trigger(A,ferry)
check(A.p:GetAttribute("SecretObbyActive")==true and Transit.zone(A.p)=="starter","ferry cannot interrupt obby")
local function padFeet(x,z)
    for _,q in ipairs(Ob.Pads) do
        if math.abs(x-q.x)<=q.w/2 and math.abs(z-q.z)<=q.d/2 then return q.y end
    end
    return 83.5
end
for i=2,#Ob.Pads do
    local q=Ob.Pads[i]
    for _=1,100 do
        local at=A.r.Position
        local dx,dz=q.x-at.X,q.z-at.Z
        local d=math.sqrt(dx*dx+dz*dz)
        local x,z=if d>.55 then at.X+dx/d*.55 else q.x,if d>.55 then at.Z+dz/d*.55 else q.z
        A.r.CFrame=CFrame.new(x,padFeet(x,z)+3,z)
        A.r.AssemblyLinearVelocity=Vector3.new((x-at.X)*30,0,(z-at.Z)*30)
        step(1/30)
        if d<.55 then break end
    end
    if not A.p:GetAttribute("SecretObbyActive") or A.r.Position.X<700 then break end
end
wait(1)
check(not A.p:GetAttribute("SecretObbyActive") and Transit.zone(A.p)=="starter","actual course returned")
check(credits(A)==credit0+350 and saved(A)==saved0 and score(A)==xp0 and tokens(A)==tok0,"obby fixed credit remains isolated")
-- Earn actual physical XP with full outer flocks and apply stage 2 from the
-- actual PetService lifetime evidence (no forged attributes or test grants).
getFerry(A)
local function fullTrip(b)
    walk(b,0,322)
    for i=1,3 do local s=O.Spots[i];walk(b,s.x,s.z) end
    walk(b,0,322);walk(b,0,380);walk(b,40,420);walk(b,98,420)
    for i=4,6 do local s=O.Spots[i];walk(b,s.x,s.z) end
    check(#(b.p:GetAttribute("Flock") or "")==11 or b.p:GetAttribute("OuterTaken"):sub(1,6)=="222222","six carried")
    walk(b,98,420);walk(b,0,420)
end
for _=1,3 do
    if Jump.snapshot(A.p).appliedStage>=2 then break end
    wait(12);fullTrip(A)
end
check(Jump.snapshot(A.p).appliedStage>=2 and A.h.JumpPower>=82,"earned outer stage 2 actually applied")
local power=A.h.JumpPower
local ats=A.r.Position
for i=1,math.ceil(2*power/196.2*30)+2 do
    local th=i/30
    A.r.CFrame=CFrame.new(ats.X,9+math.max(0,power*th-98.1*th*th),ats.Z)
    step(1/30)
end
check(Transit.zone(A.p)=="outer" and math.abs(A.r.Position.Z-420)<1 and A.h.JumpPower==power and not Jump.snapshot(A.p).flightActive,"actual entitled flight landed")
-- Actual earned stage2 flight through a moving giant. Six south ducks can
-- be banked legitimately; no reward before real landing/bank.
local gstart=giantAfter(16)
untilTime(gstart-12)
walk(A,0,518)
for i=7,8 do local q=O.Spots[i];walk(A,q.x,q.z) end
walk(A,0,565)
local beforeLeap=eventCount(A,"Leap")
local beforeCredits,beforeSaved,beforeTokens=credits(A),saved(A),tokens(A)
check(Jump.snapshot(A.p).power==82,"exact stage2 for giant")
local launch=gstart+(270-145-(3.2+42*.33))/22
untilTime(launch)
local startZ=A.r.Position.Z
for i=1,math.ceil(2*82/196.2*30)+2 do
    local th=i/30
    A.r.CFrame=CFrame.new(0,9+math.max(0,82*th-98.1*th*th),startZ+20*th)
    A.r.AssemblyLinearVelocity=Vector3.new(0,0,20)
    step(1/30)
    if A.r.Position.Z<520 then break end
end
check(eventCount(A,"Leap")==beforeLeap+1 and math.abs(A.r.Position.Z-(startZ+20*(math.ceil(2*82/196.2*30)+2)/30))<1,"actual full giant sweep landed")
check(credits(A)==beforeCredits and saved(A)==beforeSaved and tokens(A)==beforeTokens,"clearance not instant physical cash")
local worth=A.p:GetAttribute("Worth")
wait(.3)
check(eventCount(A,"Leap")==beforeLeap+1 and A.p:GetAttribute("Worth")==worth,"landing receipt cannot replay")
-- Wait for the outgoing danger to finish before returning with the full flock.
untilTime(gstart+11)
for i=9,9 do local q=O.Spots[i];walk(A,q.x,q.z) end
for i=13,15 do local q=O.Spots[i];walk(A,q.x,q.z) end
check(#(A.p:GetAttribute("Flock") or "")==11,"actual six southern pickups")
walk(A,0,518);walk(A,0,420)
check(credits(A)==beforeCredits+6 and saved(A)==beforeSaved+6 and tokens(A)==beforeTokens+48,"full challenge normal physical bank exact")
walk(A,-22,420);trigger(A,back)
check(Transit.zone(A.p)=="starter" and A.h.JumpPower==82,"earned starter stage reapplied after fresh support")
-- Cross-slice: B earned all credit from actual physical outer banks, no obby,
-- no prestige, no test-granted currency. Spend 15 while lifetime qualifies stage2.
getFerry(B)
local function lifetime(b) return petState[b.p.Name].lifetimeCreditedDucks end
-- Shared-clock changes can legitimately alter B's earlier starter banks.
-- A six-duck loop from 39 overshoots 41; never relax the exact spend test.
-- Fill in complete six-duck trips only while that cannot overshoot, then use
-- genuine single north pickups, each with an ordinary physical bank receipt.
for _=1,8 do
    if lifetime(B)>35 then break end
    wait(12);fullTrip(B)
end
for _=1,6 do
    if lifetime(B)>=41 then break end
    local life,cash,physical,token,previousXP=lifetime(B),credits(B),saved(B),tokens(B),score(B)
    local found,home=eventCount(B,"Found"),eventCount(B,"Home")
    local wave,splash,soak=eventCount(B,"Wave"),eventCount(B,"Splash"),eventCount(B,"Soak")
    check((B.p:GetAttribute("Flock") or "")=="","exact top-up starts empty")
    wait(12);walk(B,0,322);local q=O.Spots[1];walk(B,q.x,q.z)
    check(B.p:GetAttribute("OuterTaken"):sub(1,1)=="2" and eventCount(B,"Found")==found+1,"single actual north pickup")
    check(lifetime(B)==life and credits(B)==cash and saved(B)==physical and tokens(B)==token,"pickup alone never pays")
    walk(B,0,322);walk(B,0,380);walk(B,0,420)
    check((B.p:GetAttribute("Flock") or "")=="" and eventCount(B,"Home")==home+1,"one actual top-up bank")
    check(lifetime(B)==life+1 and credits(B)==cash+1 and saved(B)==physical+1 and tokens(B)==token+8 and score(B)>previousXP,"exact one physical/credit/lifetime bank")
    check(eventCount(B,"Wave")==wave and eventCount(B,"Splash")==splash and eventCount(B,"Soak")==soak,"safe north top-up no losses")
    print("ACTUAL EXACT TOP-UP",life,"->",lifetime(B))
end
local before=lifetime(B);local beforeWallet=credits(B)
check(before==41 and beforeWallet==41,"exact physical lifetime and wallet 41")
check(before>=40 and before<55 and beforeWallet==before and Jump.snapshot(B.p).appliedStage>=2,"cross-slice physical lifetime threshold")
local priorSaved,priorXP,priorTokens=saved(B),score(B),tokens(B)
context={player=B.p};Rep.Dock.PetAction.OnServerEvent:Fire(B.p,"BuyExpeditionItem","signal_pin");context=nil;wait(.35)
local state=petState[B.p.Name]
check(state.expedition.ownedItems.signal_pin and credits(B)==beforeWallet-15 and lifetime(B)==before and credits(B)<40,"real outer bank funds spent, lifetime retained")
check(state.expedition.lastReceipt.receipt.kind=="buy" and state.expedition.lastReceipt.receipt.amount==15,"actual purchase receipt")
check(saved(B)==priorSaved and score(B)==priorXP and tokens(B)==priorTokens,"purchase cannot change physical rescue/XP/tokens")
check(Pet.zoneEvidence(B.p).lifetimeCreditedDucks==before and Jump.snapshot(B.p).appliedStage>=2 and B.h.JumpPower>=82,"earned jump persists below spendable threshold")
context={player=B.p};Rep.Dock.PetAction.OnServerEvent:Fire(B.p,"BuyExpeditionItem","signal_pin");context=nil;wait(.35)
check(credits(B)==beforeWallet-15 and lifetime(B)==before,"purchase replay cannot spend twice")
context={player=B.p};Rep.Dock.PetAction.OnServerEvent:Fire(B.p,"EquipExpeditionItem","signal_pin");context=nil;wait(.35)
check(B.p:GetAttribute("ExpeditionWearable_signal")=="signal_pin" and Jump.snapshot(B.p).appliedStage>=2,"outer wardrobe equip remains server authoritative")
walk(B,-22,420);trigger(B,back)
check(Transit.zone(B.p)=="starter" and B.h.JumpPower==82 and Jump.snapshot(B.p).appliedStage==2 and lifetime(B)==before and credits(B)==26,"fresh supported starter stage2 retains earned lifetime after spend")
print("PASS cross-slice actual outer physical bank -> spend 15: lifetime",before,"wallet",credits(B),"stage2 preserved, replay denied")
print("PASS actual Main1 ferry -> two independent dry rescue routes -> exact bank -> return; hostile warp/fall, reset, skill and Main2 locked; actual obby 350; earned outer jump stage",power)
print("PASS actual Main1 ferry + north/east routes + obby350 + stage2 power",power,"; actual south giant stage1 loss, earned full sweep/landing once, six physical pickups and +48 tokens; no instant wallet reward; return and Main2 locked")
