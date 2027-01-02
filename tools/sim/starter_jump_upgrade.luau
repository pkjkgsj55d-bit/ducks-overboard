-- Actual Dock + PetService + transit prompt + generated geometry in the strict Roblox mock.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
-- Deterministic legitimate hatch roll fixture; all funding comes from actual gameplay.
Random.new=function() return {NextInteger=function(_,a,b) return if a==1 and b==10000 then 9800 else b end} end
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
local sea=Instance.new("Part");sea.Name="Mock Harbor seabed";sea.Size=Vector3.new(300,1,300);sea.Anchored=true;sea.CanQuery=true;sea.CanCollide=true;sea.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        if math.abs(from.X)<=150 and math.abs(from.Z)<=150 and from.Y>=1.6 and from.Y+ray.Y<=1.6 then
            return {Instance=sea,Position=Vector3.new(from.X,1.6,from.Z)}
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
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.18)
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

local function power()
    return Jump.snapshot(A.p).power
end
local function eq(a,b,why) check(a==b,why.." "..tostring(a).." ~= "..tostring(b)) end
local function near(a,b,why) check(math.abs(a-b)<.001,why) end
local function assertStage(n,p)
    local j=Jump.snapshot(A.p)
    eq(j.zone,"starter","private starter zone")
    eq(j.appliedStage,n,"earned stage")
    near(j.power,p,"private power")
    near(A.h.JumpPower,p,"actual Humanoid power")
    check(not j.flightActive,"settled")
end
-- Use actual authoritative starter crest timing, not a mocked hit claim.
local function starterLeap(expectedPower)
    local now=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
    local at=nil
    for cycle=math.floor(now/48)-1,math.floor(now/48)+3 do
        for _,phase in ipairs({0,15,28}) do
            local q=10+48*cycle+phase+(115-29-3.2)/14
            if q>=now+4 and (not at or q<at) then at=q end
        end
    end
    check(at,"next legacy crest")
    local epoch=Rep.Dock:GetAttribute("Epoch")
    untilTime(epoch+at-3)
    walk(A,0,-29)
    local old=eventCount(A,"Leap")
    local before=credits(A)
    check(#(A.p:GetAttribute("Flock") or "")>0,"starter duck before wave")
    local relative=14+16
    local launch=epoch+at-(expectedPower/196.2*relative-3.2)/14
    untilTime(launch)
    local peak=0
    for i=1,math.ceil(2*expectedPower/196.2*30)+2 do
        local t=i/30
        local y=math.max(0,expectedPower*t-98.1*t*t)
        peak=math.max(peak,y)
        A.r.CFrame=CFrame.new(0,9+y,-29-16*t)
        A.r.AssemblyLinearVelocity=Vector3.new(0,expectedPower-196.2*t,-16)
        step(1/30)
        check(A.r.Position.Z<-20,"legitimate leap not reset")
    end
    eq(eventCount(A,"Leap"),old+1,"one actual legacy crest")
    eq(credits(A),before,"no instant currency")
    check(not Jump.snapshot(A.p).flightActive,"actual deck landing")
    local prior=saved(A)
    walk(A,0,0)
    check(saved(A)>prior and credits(A)>before,"actual starter bank")
    print("STARTER LEAP",expectedPower,"peak",peak,"XP",score(A),"lifetime",petState.A.lifetimeCreditedDucks)
end
assertStage(1,58)
eq(Jump.snapshot(B.p).appliedStage,1,"B starts baseline")
A.p:SetAttribute("JumpAppliedPower",160);A.h.JumpPower=160
wait(.14);assertStage(1,58)
starterLeap(58)
-- Hostile jumps and teleports cannot gain anything.
local c0,s0=credits(A),saved(A)
local splash=eventCount(A,"Splash")
A.r.CFrame=CFrame.new(0,60,0);wait(.5)
check(eventCount(A,"Splash")==splash+1 and credits(A)==c0 and saved(A)==s0,"vertical forgery recovery")
wait(.1)
A.r.CFrame=CFrame.new(126,9,0);wait(.6)
check(A.r.Position.X==0 and credits(A)==c0,"old +-125 bound")
A.r.CFrame=CFrame.new(0/0,9,0);wait(.6)
check(A.r.Position.X==0 and credits(A)==c0,"nonfinite position denied before raycast")
A.r.CFrame=CFrame.new(0,0/0,0);wait(.6)
check(A.r.Position.Y<10 and credits(A)==c0,"nonfinite Y safe supported recovery")
-- Actual dry->water fall, legitimate seabed baseline jump back to deck.
walk(A,16.8,16.8)
local start=A.r.Position
for i=1,8 do
    local t=i/30
    local y=math.max(1.6,6-98.1*t*t)
    A.r.CFrame=CFrame.new(start.X+12*t,y+3,start.Z+12*t)
    step(1/30)
end
wait(.12)
check(math.abs(A.r.Position.Y-4.6)<.1 and A.h.JumpPower==58,"actual seabed baseline")
check(A.h.Health<100,"legacy water soak")
local water=A.r.Position
for i=1,18 do
    local t=i/30
    local px=water.X-11*t
    local pz=water.Z-11*t
    local y=1.6+58*t-98.1*t*t
    if M.onWalkable("starter",px,pz) then y=math.max(6,y) end
    A.r.CFrame=CFrame.new(px,y+3,pz)
    step(1/30)
end
walk(A,0,0)
assertStage(1,58)
-- Actual repeatable obby supplies lifetime credits independently of XP.
local course=workspace:FindFirstChild("SecretTideSteps")
local entry
for _,d in ipairs(course:GetDescendants()) do if d:IsA("ProximityPrompt") and d.ActionText=="Investigate" then entry=d end end
local Ob=server.cache.SecretObby
local function padFeet(x,z)
    for _,q in ipairs(Ob.Pads) do if math.abs(x-q.x)<=q.w/2 and math.abs(z-q.z)<=q.d/2 then return q.y end end
    return 83.5
end
local function obby()
    local old,px,ph,tk=credits(A),score(A),saved(A),tokens(A)
    walk(A,13.6,13.6);trigger(A,entry)
    check(A.p:GetAttribute("SecretObbyActive")==true and A.r.Position.X>700,"actual obby entrance")
    eq(A.h.JumpPower,58,"obby always baseline")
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
        if A.r.Position.X<700 then break end
    end
    wait(1)
    check(not A.p:GetAttribute("SecretObbyActive"),"obby complete")
    eq(credits(A),old+350,"actual fixed credit")
    eq(score(A),px,"no obby XP");eq(saved(A),ph,"no physical obby rescue");eq(tokens(A),tk,"no obby tokens")
end
obby();obby()
assertStage(1,58)
local function fullTrip()
    walk(A,0,322)
    for i=1,3 do local s=O.Spots[i];walk(A,s.x,s.z) end
    walk(A,0,322);walk(A,0,380);walk(A,40,420);walk(A,98,420)
    for i=4,6 do local s=O.Spots[i];walk(A,s.x,s.z) end
    check(A.p:GetAttribute("OuterTaken"):sub(1,6)=="222222","full physical flock")
    walk(A,98,420);walk(A,0,420)
end
local function earn(stage,target,expected)
    getFerry(A)
    for i=1,40 do
        if score(A)>=target then break end
        wait(12)
        fullTrip()
    end
    check(score(A)>=target,"actual XP threshold")
    check(petState.A.lifetimeCreditedDucks>=({0,40,150,500})[stage],"actual lifetime threshold")
    walk(A,-22,420);trigger(A,back)
    wait(.2)
    assertStage(stage,expected)
    starterLeap(expected)
    assertStage(stage,expected)
end
earn(2,40,82)
earn(3,175,104)
earn(4,495,128)
-- Higher stage still cannot hover beyond flight envelope.
local prior=eventCount(A,"Splash")
local pwr=A.h.JumpPower
for i=1,math.floor(pwr/196.2*30) do local t=i/30;A.r.CFrame=CFrame.new(0,9+pwr*t-98.1*t*t,0);step(1/30) end
wait(.5)
check(eventCount(A,"Splash")>prior and A.r.Position.Y<11,"hover rejected")
wait(.5);assertStage(4,128)
-- Actual earned hatch/equip at starter, strongest one of four not additive.
local function action(kind,arg,sec)
    context={player=A.p};Rep.Dock.PetAction:FireServer(kind,arg);context=nil
    wait(sec or .2)
end
local egg=server.cache.PetCatalog.Eggs[1].position
if math.abs(egg.Z)>100 then
    walk(A,0,0);walkDirect(A,-8,-20);walkDirect(A,-32,-20);walkDirect(A,-32,-162);walkDirect(A,0,-192);walkDirect(A,106,-192)
end
walkDirect(A,egg.X,egg.Z)
local t0=tokens(A)
for _=1,4 do action("Hatch","harbor",1.25) end
eq(tokens(A),t0-160,"four actual earned hatches")
local key,stack=next(petState.A.inventory)
check(stack and stack.species=="jackal" and stack.count==4,"deterministic legitimate mythic hatch fixture")
action("EquipSlots",{key,key,key,key})
eq(#petState.A.equippedSlots,4,"four owned equipped")
near(A.h.JumpPower,138.24,"strongest mythic 8% only not stacked")
-- Midair unequip changes next supported jump only, never frozen flight.
local base=A.r.Position
local flightPower=A.h.JumpPower
for i=1,math.ceil(2*flightPower/196.2*30)+2 do
    local t=i/30
    local y=math.max(0,flightPower*t-98.1*t*t)
    A.r.CFrame=CFrame.new(base.X,9+y,base.Z)
    if i==8 then
        context={player=A.p};Rep.Dock.PetAction:FireServer("EquipSlots",{});context=nil
    end
    step(1/30)
    if y>1 then near(A.h.JumpPower,flightPower,"frozen flight") end
end
wait(.15);near(A.h.JumpPower,128,"next supported no pet power")
walk(A,0,0)
-- High-level obby still baseline, return re-applies actual earned stage.
obby();wait(.15);assertStage(4,128)
-- High-level reset revokes flight; fresh actual supported body reapplies stage.
local old=A.p.Character
local m=Instance.new("Model");m.Name="A-new";m.Parent=workspace
local r=Instance.new("Part");r.Name="HumanoidRootPart";r.Size=Vector3.new(2,2,1);r.CFrame=CFrame.new(0,9,0);r.Parent=m
local h=Instance.new("Humanoid");h.Name="Humanoid";raw[h].p.Health=100;raw[h].p.MaxHealth=100;raw[h].p.HipHeight=2;raw[h].p.RigType=Enum.HumanoidRigType.R15;raw[h].p.FloorMaterial=Enum.Material.Air;h.Parent=m
raw[A.p].p.Character=m;A.p.CharacterAdded:Fire(m);A.r=r;A.h=h;wait(.4)
old:Destroy();assertStage(4,128)
eq(Jump.snapshot(B.p).appliedStage,1,"second player no inherited power")
eq(saved(B),0,"second player no inherited rewards")
-- Actual Main2 still locked despite stage4 because permit and route absent.
walkToMain2(A);trigger(A,main2)
eq(Transit.zone(A.p),"starter","Map2 still fail closed")
print("PASS actual starter stage1/2/3/4 legacy wave + physical bank, water baseline, hostile warp/hover, four-slot strongest, frozen midair unequip, obby58 and restored128, reset and second player")
