-- Actual authority regression for server-observed hitches; not native network/physics.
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
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence"}) do parent[n]={__mod=n,Parent=parent} end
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
local function gateStatus(id)
 for _,d in ipairs(geometry[id]:GetDescendants()) do if d:IsA("TextLabel") and d.Name=="GateStatus" then return d.Text end end
end
check(gateStatus("main2_gate")=="400 physical / level 10 / jump 4 / 3 certificates / prestige 1" and main2.ObjectText=="400 rescues / 3 certificates","actual earned gate copy")
check(gateStatus("main1_ferry")=="Free travel / bank first" and gateStatus("outer_ferry_back")=="Free travel / bank first" and gateStatus("storm_return")=="Free travel / bank first","actual free return labels")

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


local function eq(a,b,why) check(a==b,why.." "..tostring(a).." != "..tostring(b)) end
local E=server.cache.AcceptedMovementEvidence
check(E~=nil,"actual Dock binds server-only module")
local function read(b) return E.read(b.p) end
local function deck(b,zone)
    local m=read(b)
    check(m and m.characterIdentity==b.p.Character and m.zone==zone and m.supported and m.supportKind=="deck","actual accepted deck")
    check(math.abs(m.x-b.r.Position.X)<.25 and math.abs(m.z-b.r.Position.Z)<.25 and math.abs(m.feetY-6)<.65,"exact accepted coordinates")
    return m
end
check(E.publish==nil and E.invalidate==nil and E.leave==nil,"reader has no writer methods")
check(not pcall(function() E.bind(function()return nil end)end),"second writer bind rejected")
local a,b=deck(A,"starter"),deck(B,"starter")
check(a.characterIdentity~=b.characterIdentity and not E.continues(a,b),"players independent")
check(table.isfrozen(a) and not pcall(function() a.x=999 end),"snapshot immutable")
check(read(A)==a and not E.continues(a,a),"same sample not new motion")
-- A slower consumer deliberately skips at least one real accepted sample.
-- The 1/30 Heartbeat throttle can skip a floating-point step; wait on actual
-- sequence, bounded to eight ticks, rather than assuming every tick publishes.
for _=1,8 do
    local sample=read(A)
    if sample and sample.sequence>a.sequence+1 then break end
    step(1/30)
end
local a2=deck(A,"starter")
check(a2.sequence>a.sequence+1 and E.continues(a,a2),"legitimate skipped sequence continuous")
-- No client mirror edits can change the accepted snapshot.
A.p:SetAttribute("MapZone","stormglass")
eq(read(A).zone,"starter","private route not attribute")
A.p:SetAttribute("MapZone","starter")
walk(A,13.6,13.6)
local pad=deck(A,"starter")
check(math.abs(pad.x-13.6)<.5,"starter pad actual accepted")
-- Brief legitimate flight: airborne sample exists but cannot be a deck run,
-- even if a slower poll skips the air observations and sees next deck.
walk(A,16,16);pad=deck(A,"starter")
for i=1,9 do local t=i/30;local q=16+14*t;A.r.CFrame=CFrame.new(q,9+58*t-98.1*t*t,q);step(1/30) end
local air=read(A)
check(air and air.supported==false and air.supportKind=="air" and not M.onWalkable("starter",air.x,air.z),"actual off-deck unsupported accepted flight")
check(air.generation>pad.generation and not E.continues(pad,air),"support change breaks generation")
for i=10,math.ceil(2*58/196.2*30)+2 do local t=i/30;local q=16+14*math.max(0,.6-t);A.r.CFrame=CFrame.new(q,9+math.max(0,58*t-98.1*t*t),q);step(1/30) end
local landed=deck(A,"starter")
check(landed.generation>air.generation and not E.continues(pad,landed),"skipped air can't bridge")
-- A stale sample expires even without Heartbeat; fresh deck has new generation.
local previous=landed
clock+=.2
eq(read(A),nil,"stale getter fails closed")
step(1/30)
local fresh=deck(A,"starter")
check(fresh.generation>previous.generation and not E.continues(previous,fresh),"stale gap blocks continuation")
-- A real rejected high body pose loses evidence immediately, not after age.
previous=fresh
A.r.CFrame=CFrame.new(13.6,200,13.6);wait(.07)
eq(read(A),nil,"rejected high pose no evidence")
wait(.15);eq(read(A),nil,"settling no evidence")
wait(.5);fresh=deck(A,"starter")
check(fresh.generation>previous.generation,"recovery generation")
-- Actual true server hitch at safe supported deck: correction not publishable.
previous=fresh
step(.3)
eq(read(A),nil,"hitch rollback no fresh evidence")
wait(.12);fresh=deck(A,"starter")
check(fresh.generation>previous.generation and not E.continues(previous,fresh),"hitch discontinuity")
-- Real death/respawn invalidates immediately before next update.
previous=fresh
raw[A.h].p.Health=0;A.h.Died:Fire()
eq(read(A),nil,"dead character no evidence")
local old=A.p.Character
local m=Instance.new("Model");m.Name="A-new";m.Parent=workspace
local rr=Instance.new("Part");rr.Name="HumanoidRootPart";rr.Size=Vector3.new(2,2,1);rr.CFrame=CFrame.new(0,9,0);rr.Parent=m
local hh=Instance.new("Humanoid");hh.Name="Humanoid";raw[hh].p.Health=100;raw[hh].p.MaxHealth=100;raw[hh].p.HipHeight=2;raw[hh].p.RigType=Enum.HumanoidRigType.R15;hh.Parent=m
raw[A.p].p.Character=m;A.p.CharacterAdded:Fire(m);A.r=rr;A.h=hh
eq(read(A),nil,"new character before accepted spawn")
wait(.5);old:Destroy()
fresh=deck(A,"starter");check(fresh.characterIdentity~=previous.characterIdentity and fresh.generation>previous.generation,"fresh respawn identity")
-- Actual active secret course is excluded, including valid supported pads.
local course=workspace:FindFirstChild("SecretTideSteps")
local entry
for _,d in ipairs(course:GetDescendants()) do if d:IsA("ProximityPrompt") and d.ActionText=="Investigate" then entry=d end end
walk(A,13.6,13.6);previous=deck(A,"starter")
context={player=A.p};entry.Triggered:Fire(A.p);context=nil
eq(read(A),nil,"actual obby entry invalidates immediately")
wait(.3)
check(A.p:GetAttribute("SecretObbyActive")==true and A.r.Position.X>700,"actual course active")
eq(read(A),nil,"valid obby pad not published")
local Ob=server.cache.SecretObby
local function padFeet(x,z)
    for _,q in ipairs(Ob.Pads) do if math.abs(x-q.x)<=q.w/2 and math.abs(z-q.z)<=q.d/2 then return q.y end end
    return 83.5
end
local before=petState[A.p.Name].creditedDucks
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
wait(1);eq(petState[A.p.Name].creditedDucks,before+350,"ordinary obby exact award")
fresh=deck(A,"starter");check(fresh.generation>previous.generation,"after obby new run")
-- Actual ferry zone transit invalidates prior sample before accepted arrival.
for i=1,12 do
    walk(A,-5,0);walk(A,-5,101)
    previous=deck(A,"starter")
    context={player=A.p};ferry.Triggered:Fire(A.p);context=nil
    if Transit.zone(A.p)=="outer" then eq(read(A),nil,"gate before accepted arrival");wait(.3);break end
    walk(A,-5,0);wait(3)
end
eq(Transit.zone(A.p),"outer","actual ferry")
fresh=deck(A,"outer");check(fresh.generation>previous.generation and not E.continues(previous,fresh),"zone discontinuity")
walk(A,0,322);local spot=O.Spots[1];walk(A,spot.x,spot.z)
check(read(A).zone=="outer" and A.p:GetAttribute("Flock")~="","ordinary accepted capture")
previous=read(A)
A.r.CFrame=CFrame.new(0,200,420);wait(.07)
eq(read(A),nil,"hostile remote body invalidated")
wait(.3);fresh=deck(A,"outer");check(fresh.generation>previous.generation,"remote recovery discontinuity")
walk(A,-22,420);previous=deck(A,"outer")
context={player=A.p};back.Triggered:Fire(A.p);context=nil
eq(read(A),nil,"actual return immediately invalidated");wait(.25)
fresh=deck(A,"starter");check(fresh.generation>previous.generation,"return fresh zone")
-- Actual starter crest loses flock and invalidates immediately, even
-- though the pre-crest sample was fresh; no hazard pose is ever exposed.
local start=10+48*math.ceil((clock+12-10)/48)
wait(start-3-clock);walk(B,0,-29)
check(B.p:GetAttribute("Flock")~="","B actual carrying")
wait(start+(115-36)/14-clock)
local bFresh=deck(B,"starter")
local waves=eventCount(B,"Wave")
wait(.4)
eq(eventCount(B,"Wave"),waves+1,"actual starter crest loss")
eq(read(B),nil,"crest-rejected sample unavailable")
wait(.5)
check(deck(B,"starter").generation>bFresh.generation,"wave recovery breaks generation")
-- Quarantined malformed B cannot leak sample; A unaffected.
local aNow=read(A)
raw[B.h].p.HipHeight="broken";step(1/30);wait(.1)
eq(read(B),nil,"fault invalidated")
check(read(A) and read(A).characterIdentity==aNow.characterIdentity,"other player continues")
Players.PlayerRemoving:Fire(B.p);B.p.Parent=nil
eq(read(B),nil,"leave removes slot")
print("PASS actual accepted motion: immutable reader, 15Hz skips, support transition, stale death recovery hitch obby and transit invalidation, two-player isolation")
