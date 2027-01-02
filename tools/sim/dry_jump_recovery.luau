-- Actual generated Dock and safe/open deck. Model 60Hz server Heartbeat with
-- 40/50/70ms replicated held-jump poses, not a native physics certification.
-- Permanent late-descent regression: seed48 (70ms, phase30ms) reproduces
-- a 4.249-stud descending update arriving 33ms after the stale sample.
-- Seeds61/62 replay the exact path but contradict the arrival velocity.
local originalSeed=SEED
local badDescent=if SEED==61 then 0 elseif SEED==62 then -120 else nil
if badDescent~=nil then SEED=48 end
local A,B=once("QA"),once("Peer")
local native=SEED>=37
if native then workspace.Gravity=196.2 end
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local E=server.cache.AcceptedMovementEvidence
local J=server.cache.JumpProgressionService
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
local function walk(x,z)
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
local carrier=SEED>12 and SEED<=24
local moving=carrier or SEED>=25 and SEED<=36 or SEED>=49
local phase=(SEED-1)%12+1
local cx,cz=if carrier then -110 else -85.9,if carrier then -54 else -165.6
walk(-32,-192);walk(-32,-160)
if carrier then walk(-110,-160);walk(-110,-54) else walk(-85.9,-160);walk(-85.9,-165.6) end
local ev=E.read(A.p)
check(ev and ev.supportKind=="deck" and J.snapshot(A.p).power==58,"genuine baseline launch")
check(not carrier or #A.p:GetAttribute("Flock")>0,"real carrier")
local peer,peerPos=stats(B),B.r.Position
local physicalPower=if native then 71 else 58
local duration=2*physicalPower/196.2
local function body(age) local ph=age%duration;return 6+physicalPower*ph-98.1*ph^2,physicalPower-196.2*ph end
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
if moving then walk(xAt(0),cz);lastX=xAt(0) end
local expectedFlock=A.p:GetAttribute("Flock")
local descentProbe=nil
local witnessedDescent=false
for f=1,240 do
    local age=f/60
    local before=stats(A)
    if age>=nextPacket-1e-6 then
        while nextPacket+dt<=age+1e-6 do nextPacket+=dt end
        local fy,v
        if pending and age>=pending.ack then fy,v=6,0;pending.sent=true
        else fy,v=body(math.max(0,nextPacket-launchStart)) end
        -- Exact observed prior/current packet pair from the failing phase.
        if SEED==48 and not descentProbe and not witnessedDescent
            and math.abs(fy-7.213)<.015 and math.abs(A.r.Position.Y-3-11.462)<.015 then
            descentProbe=age
            if badDescent~=nil then v=badDescent end
        end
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
    if descentProbe then
        if badDescent~=nil then
            if math.abs(current.X)<.1 and math.abs(current.Z)<.1 then
                check(e==nil and not J.snapshot(A.p).flightActive,"bad descent grants evidence")
                same(stats(A),before,"bad descent no progression")
                same(stats(B),peer,"peer");check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
                print("PASS BAD LATE DESCENT GUARD",originalSeed,badDescent)
                return
            end
            check(age-descentProbe<=.10,"wrong arrival velocity unexpectedly rescued")
        elseif e==nil and not J.snapshot(A.p).flightActive and (current-requested).Magnitude<.1 then
            witnessedDescent=true
            descentProbe=nil
            same(stats(A),before,"late natural descent no progression")
            check(not Obby.canEnter(A.p),"late natural descent has no gate proof")
        elseif age-descentProbe>.10 then error("exact descending discrepancy did not enter non-grant quarantine") end
    end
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
            check(age>=pending.ack,"premature ground confirmation")
            if A.p:GetAttribute("Flock")=="" then check(Obby.canEnter(A.p),"fresh empty harbor readiness") end
            pending=nil
            launchStart=age
            nextPacket=age+dt
            restarts+=1
        else
            check(e==nil,"pending nondeck evidence")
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
    check(e and e.supported and e.supportKind=="deck","final ground confirmation")
    same(stats(A),before,"final confirmation progress")
    restarts+=1
end
same(stats(B),peer,"peer unchanged")
check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
check(corrections==restarts,"bound correction transitions")
if SEED==48 then check(witnessedDescent,"exact late descending quarantine was exercised") end
check(not carrier or #A.p:GetAttribute("Flock")>0,"genuine carried flock retained")
print("PASS DRY HELD",SEED,dt,offset,"moving",moving,"correction",corrections,"confirmed",restarts,"stale",staleFrames)
