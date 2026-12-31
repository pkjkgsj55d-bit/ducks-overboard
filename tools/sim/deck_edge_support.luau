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
local function flock(b) return b.p:GetAttribute("Flock") or "" end
local function losses(b) return eventCount(b,"Splash")+eventCount(b,"Wave") end
local function wallet(b) return petState[b.p.Name].creditedDucks end
local function tokens(b) return petState[b.p.Name].tokens end
local function saved(b) return b.p:GetAttribute("Saved") end
local function score(b) return b.p:GetAttribute("Score") end
local E=server.cache.AcceptedMovementEvidence
local function count(b)
 local f=flock(b);if f=="" then return 0 end
 return select(2,f:gsub(",",""))+1
end
local function snapshot(b) return {wallet(b),tokens(b),saved(b),score(b)} end
local function unchanged(b,old,why)
 eq(wallet(b),old[1],why.." wallet");eq(tokens(b),old[2],why.." tokens")
 eq(saved(b),old[3],why.." physical");eq(score(b),old[4],why.." XP")
end
local function hold(b,x,z,feet,seconds)
 for i=1,math.ceil(seconds*30) do
  b.r.CFrame=CFrame.new(x,feet+3,z)
  b.r.AssemblyLinearVelocity=Vector3.zero
  step(1/30)
  if math.abs(b.r.Position.X-x)>.2 or math.abs(b.r.Position.Z-z)>.2 then return false end
 end
 return true
end
-- Actual east pier, early calm moment. A player with a duck stands half a
-- stud beyond the body-center edge, still within normal foot footprint.
walk(A,29,0);check(count(A)>0,"actual starter pickup")
walk(A,33,8.5)
check(M.onWalkable("starter",33,8.5) and not M.onWalkable("starter",33,9.6),"real authored pier edge")
local n,old=count(A),snapshot(A)
A.r.CFrame=CFrame.new(33,9,9.0);step(1/30)
A.r.CFrame=CFrame.new(33,9,9.6);step(1/30)
check(hold(A,33,9.6,6,1),"legitimate supported starter edge reset")
eq(count(A),n,"starter edge retained flock")
unchanged(A,old,"starter edge")
local e=E.read(A.p);check(e and e.supported and e.supportKind=="deck","starter edge actual accepted support")
-- A real sampled touchdown at the same edge must permit ordinary relaunch,
-- never synthesize a landing if both observations are airborne.
local function bounceAt(b,x,z,power)
 local flight=Jump.snapshot(b.p)
 check(not flight.flightActive,"verified launch")
 for i=1,math.ceil(2*power/196.2*30)+1 do
  local t=i/30
  b.r.CFrame=CFrame.new(x,9+math.max(0,power*t-98.1*t*t),z)
  step(1/30)
  check(math.abs(b.r.Position.X-x)<.2 and math.abs(b.r.Position.Z-z)<.2,"edge jump reset")
 end
 check(not Jump.snapshot(b.p).flightActive,"actual sampled landing")
end
bounceAt(A,33,9.6,58);bounceAt(A,33,9.6,58)
eq(count(A),n,"starter supported sampled hops kept flock")
-- Move back onto actual deck, bank once and exercise genuine outer zone.
walk(A,33,8.5);walk(A,33,0);walk(A,0,0)
eq(saved(A),old[3]+n,"actual starter bank once")
for i=1,12 do
 walk(A,-5,0);walk(A,-5,101);trigger(A,ferry)
 if Transit.zone(A.p)=="outer" then break end
 walk(A,-5,0);wait(3)
end
eq(Transit.zone(A.p),"outer","actual ferry")
walk(A,0,322);local s=O.Spots[1];walk(A,s.x,s.z)
check(count(A)>0,"actual outer pickup")
local z=245-math.sqrt(82^2-60^2)
walk(A,0,245);walk(A,60,z+.5)
local n,old=count(A),snapshot(A)
check(M.onWalkable("outer",60,z+.5) and not M.onWalkable("outer",60,z-.55),"actual circular edge")
A.r.CFrame=CFrame.new(60,9,z);step(1/30)
A.r.CFrame=CFrame.new(60,9,z-.55);step(1/30)
check(hold(A,60,z-.55,6,1),"legitimate supported outer edge reset")
eq(count(A),n,"outer edge retained flock")
unchanged(A,old,"outer edge")
local e=E.read(A.p);check(e and e.supported and e.supportKind=="deck","outer edge actual accepted support")
bounceAt(A,60,z-.55,58);eq(count(A),n,"outer supported sampled hop")
-- More than a normal foot-width outside support is not a deck. Ordinary
-- hover freezes and invalid positions still lose carry, with no reward.
A.r.CFrame=CFrame.new(60,9,z-3);step(1/30);wait(.7)
eq(count(A),0,"unsupported outside edge loses flock")
unchanged(A,old,"invalid edge no reward")
eq(Transit.zone(B.p),"starter","peer isolated")
-- Same visible airborne trajectory can be a real between-packets bounce or
-- fabricated relaunch. Without a real deck sample, do NOT create a landing.
wait(.4)
local oldB=snapshot(B)
local bx,bz=B.r.Position.X,B.r.Position.Z
local beforeLeap=eventCount(B,"Leap")
local rejected=false
local initialEvidence=E.read(B.p)
local previousSequence=initialEvidence and initialEvidence.sequence or 0
for i=1,24 do
 local u=i/30
 local y=58*u-98.1*u*u
 if i>=18 then local v=(i-18)/30+.025;y=58*v-98.1*v*v end
 check(y>.65,"probe must never present a supported landing")
 B.r.CFrame=CFrame.new(bx,9+y,bz);step(1/30)
 if B.r.Position.Y<9+y-.3 or math.abs(B.r.Position.X-bx)>.3 or math.abs(B.r.Position.Z-bz)>.3 then rejected=true;break end
 local e=E.read(B.p);if e and e.sequence>previousSequence then check(not e.supported,"no new synthetic support published");previousSequence=e.sequence end
end
check(rejected,"unobserved airborne relaunch must remain denied")
eq(eventCount(B,"Leap"),beforeLeap,"no unobserved landing reward")
unchanged(B,oldB,"unobserved relaunch")
print("PASS actual starter/outer edge support, real sampled hops, no inferred landing, unsupported outside edge denied, exact physical bank and peer isolation")