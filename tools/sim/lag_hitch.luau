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
local failed=0
local function expected(name,before,b)
    local kept=flock(b)==before
    print(if kept then "kept" else "LOST",name,"before",before,"after",flock(b))
    if not kept then failed+=1 end
end
-- Actual starter pickup long before first moving crest.
walk(A,0,-29)
check(#flock(A)>0,"starter carried pickup")
local before=flock(A)
local launch=clock
for i=1,3 do local t=i/30; A.r.CFrame=CFrame.new(0,9+58*t-98.1*t*t,-29);step(1/30) end
local t=clock-launch+.3
A.r.CFrame=CFrame.new(0,9+58*t-98.1*t*t,-29);step(.3)
expected("starter airborne true server hitch .3",before,A)
eq(server.cache.AcceptedMovementEvidence.read(A.p),nil,"corrected air no sample")
-- After correction/old loss, get to actual ferry empty.
wait(.5);walk(A,0,0);wait(.5)
for i=1,10 do
    walk(A,-5,0);walk(A,-5,101);trigger(A,ferry)
    if Transit.zone(A.p)=="outer" then break end
    walk(A,-5,0);wait(3)
end
eq(Transit.zone(A.p),"outer","actual ferry")
walk(A,0,322);local spot=O.Spots[1];walk(A,spot.x,spot.z)
check(#flock(A)>0,"outer carried pickup")
before=flock(A)
step(.3)
expected("outer stationary true server hitch .3",before,A)
eq(server.cache.AcceptedMovementEvidence.read(A.p),nil,"corrected remote ground no sample")
wait(.15);step(.5);expected("outer stationary true server hitch .5",before,A)
if failed>0 then error("BASELINE losses "..failed,0) end
local function count(b)
    local f=flock(b)
    if f=="" then return 0 end
    local _,commas=string.gsub(f,",","")
    return commas+1
end
local function noEconomy(b,old,why)
    eq(wallet(b),old[1],why.." wallet");eq(tokens(b),old[2],why.." tokens")
    eq(saved(b),old[3],why.." physical");eq(score(b),old[4],why.." XP")
end
local function snapshot(b) return {wallet(b),tokens(b),saved(b),score(b)} end
-- The second north site is spaced far enough from the first for ordinary
-- movement to approach outside capture radius (but inside 8-stud rollback).
local second=O.Spots[2]
walk(A,0,322)
walk(A,second.x,second.z+5.1)
local old=snapshot(A)
local oldFlock=count(A)
local oldTaken=A.p:GetAttribute("OuterTaken")
A.r.CFrame=CFrame.new(second.x,9,second.z)
step(.3)
eq(A.p:GetAttribute("OuterTaken"),oldTaken,"rejected hitch pose can't capture")
eq(count(A),oldFlock,"hitch retains valid flock only")
noEconomy(A,old,"capture rollback")
check(math.abs(A.r.Position.Z-(second.z+5.1))<.2,"actual short rollback")
walk(A,second.x,second.z)
eq(count(A),oldFlock+1,"fresh accepted capture")
walk(A,0,322);walk(A,0,400)
old=snapshot(A);oldFlock=count(A)
check(oldFlock>0,"carry outside actual bank")
A.r.CFrame=CFrame.new(0,9,404);step(.3)
eq(count(A),oldFlock,"rejected bank pose not consumed")
noEconomy(A,old,"bank rollback")
walk(A,0,420)
eq(saved(A),old[3]+oldFlock,"fresh supported bank exact physical")
eq(wallet(A),old[1]+oldFlock,"fresh ordinary credits")
eq(tokens(A),old[2]+8*oldFlock,"fresh ordinary tokens")
wait(.3);eq(wallet(A),old[1]+oldFlock,"bank replay denied")
-- Normal client silence isn't a server hitch. Small catchup within existing
-- budget is accepted; large movement and unsupported hover are still denied.
walk(A,0,322);wait(12);walk(A,spot.x,spot.z)
local held=count(A);check(held>0,"carry for client gaps")
local x,z=A.r.Position.X,A.r.Position.Z
wait(.2);A.r.CFrame=CFrame.new(x,9,z+3.6);step(1/30)
eq(count(A),held,"ordinary small client gap fits existing credit")
old=snapshot(A)
wait(.6);A.r.CFrame=CFrame.new(x,9,z+22);step(1/30);wait(.3)
eq(count(A),0,"ordinary client warp denied")
noEconomy(A,old,"client warp")
walk(A,0,322);walk(A,spot.x,spot.z)
check(count(A)>0,"carry for hover")
old=snapshot(A)
local xx,zz=A.r.Position.X,A.r.Position.Z
for i=1,9 do local u=i/30;A.r.CFrame=CFrame.new(xx,9+58*u-98.1*u*u,zz);step(1/30) end
wait(.6)
eq(count(A),0,"ordinary airborne frozen/hover remains fail-closed")
noEconomy(A,old,"hover")
-- Even a real server hitch cannot legalize an impossible 22-stud pose.
walk(A,0,322);walk(A,spot.x,spot.z)
check(count(A)>0,"carry before server hitch warp")
old=snapshot(A)
A.r.CFrame=CFrame.new(spot.x,9,spot.z+22);step(.3);wait(.2)
eq(count(A),0,"true hitch still denies out-of-budget warp")
noEconomy(A,old,"server hitch warp")
walk(A,0,322);walk(A,spot.x,spot.z)
check(count(A)>0,"carry before oversized hitch")
step(.8);wait(.2)
eq(count(A),0,"oversized hitch remains fail-closed")
-- Genuine active south crest during a long server frame cannot be bypassed.
local cycle=math.ceil((workspace:GetServerTimeNow()+30-18)/64)
local begin=18+64*cycle
local south=O.Spots[7]
walk(A,0,420);walk(A,0,518);walk(A,south.x,south.z)
check(count(A)>0,"actual south carry")
local class=M.waveAt("outer",3,begin)
check(class~=nil,"actual next south crest")
local target=begin+(270-(south.z-420+7))/class.speed
wait(target-workspace:GetServerTimeNow())
check(count(A)>0,"before active crest")
old=snapshot(A)
step(.3);wait(.15)
eq(count(A),0,"no hitch rollback inside possible giant crest")
noEconomy(A,old,"giant hitch no payout")
-- A deliberately broken simulated B character cannot stop A's ordinary bank.
raw[B.h].p.HipHeight="broken"
wait(.2);walk(A,0,322);walk(A,spot.x,spot.z)
local finalCarry=count(A);check(finalCarry>0,"A captures despite B fault")
old=snapshot(A)
walk(A,0,322);walk(A,0,420)
eq(saved(A),old[3]+finalCarry,"A valid bank despite B fault")
eq(wallet(A),old[1]+finalCarry,"A normal credits despite B fault")
raw[B.h].p.HipHeight=2
-- B is quarantined until a new character; no partial accepted motion.
local oldB=B.p.Character
local m=Instance.new("Model");m.Name="B-respawn";m.Parent=workspace
local rr=Instance.new("Part");rr.Name="HumanoidRootPart";rr.Size=Vector3.new(2,2,1);rr.CFrame=CFrame.new(0,9,0);rr.Parent=m
local hh=Instance.new("Humanoid");hh.Name="Humanoid";raw[hh].p.Health=100;raw[hh].p.MaxHealth=100;raw[hh].p.HipHeight=2;raw[hh].p.RigType=Enum.HumanoidRigType.R15;hh.Parent=m
raw[B.p].p.Character=m;B.p.CharacterAdded:Fire(m);B.r=rr;B.h=hh;wait(.5);oldB:Destroy()
eq(Transit.zone(B.p),"starter","B new character recovers")
local start=10+48*math.ceil((clock+12-10)/48)
wait(start-3-clock);walk(B,0,-29)
check(count(B)>0,"B resumes ordinary gameplay after fault")
local oldBMoney=snapshot(B)
wait(start+(115-36)/14-clock)
check(count(B)>0,"B retains flock before true starter crest")
step(.3);wait(.1)
eq(count(B),0,"starter crest cannot be dodged by hitch correction")
noEconomy(B,oldBMoney,"starter crest hitch no payout")
walk(A,-22,420);trigger(A,back);eq(Transit.zone(A.p),"starter","actual ordinary return after hitch")
eq(A.h.JumpPower,58,"starter fresh support remains baseline")
-- Actual secret-course authority, rather than Dock, owns active movement.
local course=workspace:FindFirstChild("SecretTideSteps")
local entry
for _,d in ipairs(course:GetDescendants()) do if d:IsA("ProximityPrompt") and d.ActionText=="Investigate" then entry=d end end
local Ob=server.cache.SecretObby
old=snapshot(A)
walk(A,13.6,13.6);trigger(A,entry)
check(A.p:GetAttribute("SecretObbyActive")==true and A.r.Position.X>700,"actual obby enters")
local obbyAt=A.r.Position
step(.3)
check(A.p:GetAttribute("SecretObbyActive")==true and (A.r.Position-obbyAt).Magnitude<1,"Dock doesn't touch obby at hitch")
noEconomy(A,old,"obby hitch no grant")
eq(A.h.JumpPower,58,"obby unchanged baseline")
local function padFeet(x,z)
    for _,q in ipairs(Ob.Pads) do if math.abs(x-q.x)<=q.w/2 and math.abs(z-q.z)<=q.d/2 then return q.y end end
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
    if A.r.Position.X<700 then break end
end
wait(1)
check(not A.p:GetAttribute("SecretObbyActive"),"obby complete normally after hitch")
eq(wallet(A),old[1]+350,"exact fixed legitimate obby grant once")
eq(tokens(A),old[2],"no obby token");eq(saved(A),old[3],"no obby physical");eq(score(A),old[4],"no obby XP")
wait(.2);eq(wallet(A),old[1]+350,"no obby receipt replay")
print("PASS known safe true server hitches, no capture/bank on rejected pose, ordinary client warp/hover denied, active giant not bypassed, per-character fault isolation and return")
