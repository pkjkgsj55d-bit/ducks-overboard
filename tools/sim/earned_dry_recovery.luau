-- Actual generated geometry and legitimately earned stage. Replication model only.
-- Regression seeds 9 (stationary70ms) and 16 (carrying/moving40ms) were prior failures.
-- Run: python tools/sim/run.py earned_dry_recovery --seed 9 (then --seed 16).
serve("SecretObbyCourse")
local A,B=once("A"),once("B")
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
assertStage(1,58)
walk(A,0,0)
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
    assertStage(stage,expected)
end
earn(2,40,82)
if SEED>24 then earn(3,175,104) end
if SEED>48 then earn(4,495,128) end

local E=server.cache.AcceptedMovementEvidence
local J=Jump
local Obby=server.cache.SecretObbySession
local g=workspace.MapExpansionPreview
local all={workspace.Harbor,g.StarterLink}
local function floorAt(x,z)
    local hit=methods.Raycast(workspace,Vector3.new(x,20,z),Vector3.new(0,-22,0),{FilterDescendantsInstances=all})
    return hit and hit.Position.Y or nil
end
local function stats(P)
    return {P.p:GetAttribute("Flock"),P.p:GetAttribute("Saved"),P.p:GetAttribute("Score"),petState[P.p.Name].creditedDucks,petState[P.p.Name].tokens,P.h.Health}
end
local function same(a,b,why)
    for k=1,6 do check(a[k]==b[k],why.." field "..k) end
end
local function put(x,z,fy,vy,dt)
    local old=A.r.Position
    A.r.CFrame=CFrame.new(x,fy+3,z)
    A.r.AssemblyLinearVelocity=Vector3.new((x-old.X)/dt,vy,(z-old.Z)/dt)
    step(dt)
    local p=A.r.Position
    return math.abs(p.X-x)<.1 and math.abs(p.Z-z)<.1 and math.abs(p.Y-3-fy)<.1
end
local function walkDry(x,z)
 for _=1,4000 do
    local at=A.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx^2+dz^2)
    if d<.03 then A.r.AssemblyLinearVelocity=Vector3.zero;wait(.15);return end
    local go=math.min(d,16/30)
    local nx,nz=at.X+dx/d*go,at.Z+dz/d*go
    check(floorAt(nx,nz)==6,"actual deck route")
    check(put(nx,nz,6,0,1/30),"walk reset")
 end
 error("walk")
end
local carrier=((SEED-1)%24)>=12
local moving=carrier
local phase=(SEED-1)%12+1
local cx,cz=if carrier then -110 else -85.9,if carrier then -54 else -165.6
walkDry(-8,-20);walkDry(-32,-20);walkDry(-32,-160)
if carrier then walkDry(-110,-160);walkDry(-110,-54) else walkDry(-85.9,-160);walkDry(-85.9,-165.6) end
local pwr=A.h.JumpPower
local ev=E.read(A.p)
check(ev and ev.supportKind=="deck" and J.snapshot(A.p).power==pwr,"genuine earned launch")
check(not carrier or #A.p:GetAttribute("Flock")>0,"real carrier")
local peer,peerPos=stats(B),B.r.Position
local duration=2*pwr/196.2
local function body(age) local ph=age%duration;return 6+pwr*ph-98.1*ph^2,pwr-196.2*ph end
local rates={.04,.05,.07}
local dt=rates[math.floor((phase-1)/4)+1]
local offset=((phase-1)%4)*.01
local ackDelay=({0,.06,.10})[((phase-1)%3)+1]
local nextPacket,launchStart=offset,0
local corrections,restarts,staleFrames=0,0,0
local pending=nil
local lastX=cx
local function xAt(age)
    if not moving then return cx end
    local a=(age*16)%24
    return cx+(if a<=12 then a-6 else 18-a)
end
-- At time0 body really is at cx. A moving model starts matching xAt(0)
-- rather than silently teleport to the triangular path.
if moving then walkDry(xAt(0),cz);lastX=xAt(0) end
local expectedFlock=A.p:GetAttribute("Flock")
for f=1,240 do
    local age=f/60
    local before=stats(A)
    if age>=nextPacket-1e-6 then
        while nextPacket+dt<=age+1e-6 do nextPacket+=dt end
        local fy,v
        if pending and age>=pending.ack then fy,v=6,0;pending.sent=true
        else fy,v=body(math.max(0,nextPacket-launchStart)) end
        local x=xAt(nextPacket)
        check(floorAt(x,cz)==6,"real center support along walking path")
        A.r.CFrame=CFrame.new(x,fy+3,cz)
        A.r.AssemblyLinearVelocity=Vector3.new((x-lastX)/dt,v,0)
        lastX=x
        nextPacket+=dt
    end
    local requested=A.r.Position
    step(1/60)
    local current=A.r.Position
    local e=E.read(A.p)
    if (current-requested).Magnitude>.1 then
        check(math.abs(current.X-requested.X)<.1 and math.abs(current.Z-requested.Z)<.1 and math.abs(current.Y-9)<.1,"lighthouse/invalid horizontal correction")
        check(e==nil and not J.snapshot(A.p).flightActive,"correction grants evidence/flight")
        same(stats(A),before,"correction/pending changed progress")
        if not pending then
            pending={ack=age+ackDelay,sent=false}
            corrections+=1
            if expectedFlock=="" then check(not Obby.canEnter(A.p),"pending dry obby readiness") end
        else staleFrames+=1 end
    end
    if pending then
        if e and e.supported and e.supportKind=="deck" then
            check(age>=pending.ack and A.h.JumpPower==pwr,"premature ground confirmation or missing actual earned power")
            if A.p:GetAttribute("Flock")=="" then check(Obby.canEnter(A.p),"fresh empty harbor readiness") end
            pending=nil
            launchStart=age
            nextPacket=age+dt
            restarts+=1
        else
            check(e==nil,"pending nondeck evidence")
            check(A.h.JumpPower==pwr,"earned power remains applied while granting no evidence")
            same(stats(A),before,"pending frame changes progress")
        end
    end
    check(math.abs(A.r.Position.X-cx)<10 and math.abs(A.r.Position.Z-cz)<.1,"unexpected lighthouse reset")
end
if pending then
    local before=stats(A)
    A.r.CFrame=CFrame.new(A.r.Position.X,9,cz);A.r.AssemblyLinearVelocity=Vector3.zero
    wait(.18)
    local e=E.read(A.p)
    check(e and e.supported and e.supportKind=="deck" and A.h.JumpPower==pwr,"final ground confirmation")
    same(stats(A),before,"final confirmation progress")
    restarts+=1
end
same(stats(B),peer,"peer unchanged")
check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
check(corrections==restarts,"bound correction transitions")
check(not carrier or #A.p:GetAttribute("Flock")>0,"genuine carried flock retained")
print("PASS EARNED DRY HELD",pwr,SEED,dt,offset,"moving",moving,"correction",corrections,"confirmed",restarts,"stale",staleFrames)
