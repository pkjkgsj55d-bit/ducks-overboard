-- Actual full Dock and generated deck, baseline 58. Adversarial variants
-- deliberately distinguish local down-correction from original fail-closed.
local A,B=once("QA"),once("Peer")
-- Explicit mock gravity activates the same native R15 branch (not real physics).
if SEED>=9 and SEED~=21 then workspace.Gravity=if SEED==9 then 196.1999969482422 else 196.2 end
-- 13..20 replay original guards with calibrated native branch active.
if SEED>=13 and SEED<=20 then SEED-=12 end
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local E=server.cache.AcceptedMovementEvidence
local J=server.cache.JumpProgressionService
local Obby=server.cache.SecretObbySession
local g=workspace.MapExpansionPreview
local all={workspace.Harbor,g.StarterLink}
local function hitAt(x,z) return methods.Raycast(workspace,Vector3.new(x,20,z),Vector3.new(0,-22,0),{FilterDescendantsInstances=all}) end
local function floorAt(x,z) local q=hitAt(x,z);return q and q.Position.Y or nil end
local function stats(P) return {P.p:GetAttribute("Flock"),P.p:GetAttribute("Saved"),P.p:GetAttribute("Score"),petState[P.p.Name].creditedDucks,petState[P.p.Name].tokens,P.h.Health} end
local function same(a,b,why,first,last)
    for k=first or 1,last or 6 do check(a[k]==b[k],why.." field "..k) end
end
local function petAction(action,arg)
    context={player=A.p};Rep.Dock.PetAction:FireServer(action,arg);context=nil
end
local function put(x,z,fy,vy,dt)
    local old=A.r.Position
    A.r.CFrame=CFrame.new(x,fy+3,z);A.r.AssemblyLinearVelocity=Vector3.new((x-old.X)/dt,vy,(z-old.Z)/dt)
    step(dt)
    local p=A.r.Position
    return math.abs(p.X-x)<.1 and math.abs(p.Z-z)<.1 and math.abs(p.Y-3-fy)<.1
end
local function walk(x,z)
    for _=1,4000 do
        local at=A.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx^2+dz^2)
        if d<.03 then A.r.AssemblyLinearVelocity=Vector3.zero;wait(.15);return end
        local move=math.min(d,16/30);local nx,nz=at.X+dx/d*move,at.Z+dz/d*move
        check(floorAt(nx,nz)==6 and put(nx,nz,6,0,1/30),"actual dry route")
    end
    error("walk")
end
local legacy=SEED==5 or SEED==8
local x,z=if legacy then -80 else -85.9,if legacy then 7 else -165.6
if SEED==8 then
    walk(106,-192);walk(106,-182);math.randomseed(3)
    local tokens=petState[A.p.Name].tokens;petAction("Hatch","harbor");wait(1.5)
    check(petState[A.p.Name].tokens==tokens-40 and petState[A.p.Name].owned.sproutling,"actual owned scoop")
    petAction("Equip","sproutling");wait(.3);check(petState[A.p.Name].equipped=="sproutling","actual equipped")
    walk(106,-192);walk(0,-192)
end
walk(-32,-192)
if legacy then
    walk(-32,-20);walk(-8,-20);walk(0,0)
    for _=1,1800 do local w,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),4);if not w and eta>=10 then break end;step(1/30) end
    walk(0,7);walk(x,z)
else walk(-32,-160);walk(x,-160);walk(x,z) end
check(E.read(A.p) and E.read(A.p).supportKind=="deck" and J.snapshot(A.p).power==58,"actual verified dry launch")
if SEED==5 then
    local found=false
    for _=1,1800 do
        local w=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),4)
        if w and w>=100 and w<=101 then found=true;break end
        step(1/30)
    end
    check(found and math.abs(A.r.Position.X-x)<.1,"actual live crest approach")
end
local before,peer,peerPos=stats(A),stats(B),B.r.Position
if SEED==21 then
    -- Moderate first-packet timing discrepancy on real wave-free deck.
    -- Height validation rejects the body but natural quarantine does not
    -- teleport or grant movement, flight, reward, skill or portal proof.
    check(put(x,z,12.70,45,.042),"ordinary dry native-shaped burst reset")
    check(E.read(A.p)==nil and not J.snapshot(A.p).flightActive,"quarantine granted initial proof")
    check(not Obby.canEnter(A.p),"quarantine allowed gate")
    for _,q in ipairs({{.05,14.2,37},{.05,15.6,27},{.05,16.2,10},{.05,16.1,-2},
        {.05,15.6,-12},{.05,14.4,-24},{.05,12.8,-33},{.05,10.8,-43},{.05,8.1,-54}}) do
        check(put(x,z,q[2],q[3],q[1]),"natural dry landing interrupted")
        check(E.read(A.p)==nil and not J.snapshot(A.p).flightActive,"quarantine granted airborne proof")
        same(stats(A),before,"quarantine progress")
    end
    check(put(x,z,6,-60,.05),"natural landing reset")
    A.r.AssemblyLinearVelocity=Vector3.zero;wait(.18)
    check(E.read(A.p) and E.read(A.p).supportKind=="deck" and Obby.canEnter(A.p),"fresh actual supported deck not restored")
    same(stats(A),before,"natural landing progress")
    same(stats(B),peer,"peer");check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
    print("PASS STAGE1 NATURAL DRY QUARANTINE")
    return
end
if SEED>=9 then
    -- Native Mac logs at configured 58 and gravity 196.2. Sample positions
    -- and velocities rather than claiming this fixture runs Roblox physics.
    if SEED==9 or SEED==10 then
        local sequence=if SEED==9 then {
            {.042,12.042,36.741},{.038,13.809,34},{.05,14.964,31},
            {.047,16.518,30.513},{.05,17.1,19},{.05,17.6,9},
            {.05,17.6,-1},{.05,17.1,-11},{.05,16.0,-21},
            {.05,14.3,-31},{.05,12.1,-41},{.05,9.5,-51},{.05,6,-61},
        } else {
            {.04,8.7,60},{.04,10.9,52},{.04,12.957,43},
            {.05,15.578,37},{.052,16.632,26.970},
            {.05,17.6,16},{.05,18.1,6},{.05,18,-4},
            {.05,17.3,-14},{.05,16,-24},{.05,14.2,-34},
            {.05,11.9,-44},{.05,9.1,-54},{.05,6,-64},
        }
        for i,q in ipairs(sequence) do
            check(put(x,z,q[2],q[3],q[1]),"native-shaped sample "..i)
            check(J.snapshot(A.p).power==58,"physical envelope changed entitlement")
        end
        check(E.read(A.p) and E.read(A.p).supportKind=="deck","genuine landed evidence")
        same(stats(A),before,"native-shaped flight progress")
    else
        local fy=if SEED==11 then 14 else 12.04
        local vy=if SEED==12 then 120 else 36.741
        check(not put(x,z,fy,vy,.042),"excessive first-air burst was accepted")
        check(math.abs(A.r.Position.X)<.1 and math.abs(A.r.Position.Z)<.1,"bad burst not fail-closed")
    end
    same(stats(B),peer,"peer")
    check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
    print("PASS NATIVE SHAPED",SEED)
    return
end
local duration=2*58/196.2
local function body(age) local ph=age%duration;return 6+58*ph-98.1*ph^2,58-196.2*ph end
local removed={}
local function restore()
    for _,q in ipairs(removed) do q[1].Parent=q[2] end
end
local pending=false
local elapsed=0
for i=1,50 do
    local t=.01+(i-1)*.04
    local fy,v=body(t)
    local px=x
    if SEED==1 and t>=.29 then fy,v=14.57,0 end -- hover deliberately
    if SEED==2 and t>=.65 then fy,v=20,120 end -- vertical burst
    if SEED==3 and t>=.65 then px=x+40 end -- raw horizontal warp
    if SEED==4 and t>=.61 and #removed==0 then
        local hit=hitAt(x,z)
        while hit and math.abs(hit.Position.Y-6)<.01 do
            table.insert(removed,{hit.Instance,hit.Instance.Parent});hit.Instance.Parent=nil
            hit=hitAt(x,z)
        end
        check(#removed>0 and (not hit or math.abs(hit.Position.Y-6)>.1),"actual support removed")
    end
    if SEED==7 and pending then px=x+40 end
    local ok=put(px,z,fy,v,t-elapsed);elapsed=t
    if not ok then
        local p=A.r.Position
        if math.abs(p.X-x)<.1 and math.abs(p.Z-z)<.1 and math.abs(p.Y-9)<.1 then
            check(SEED>=5,"invalid flight was rescued")
            check(E.read(A.p)==nil and not J.snapshot(A.p).flightActive,"pending grants authority")
            same(stats(A),before,"pending changed progress")
            if SEED==6 then check(not Obby.canEnter(A.p),"pending empty harbor gate") end
            if SEED==5 then
                -- A broad warning radius is not an actual hitbox. This
                -- modest dry rebound occurred ~11 studs ahead of the crest.
                -- It may stop locally without any evidence or progress.
                local waves=0
                for _,e in ipairs(events) do if e.to==A.p.Name and e[1]=="Wave" then waves+=1 end end
                wait(.16)
                check(E.read(A.p) and E.read(A.p).supportKind=="deck","exact clear revalidated actual deck")
                same(stats(A),before,"exact clear no progress",2,5)
                -- Staying on the same exposed deck until the actual solid
                -- wave reaches it still incurs real loss, not clearance.
                wait(1.4)
                local after=0
                for _,e in ipairs(events) do if e.to==A.p.Name and e[1]=="Wave" then after+=1 end end
                check(after==waves+1 and math.abs(A.r.Position.X)<.1 and math.abs(A.r.Position.Z)<.1,"actual later wave loss")
                same(stats(A),before,"no false near-wave grant",2,5)
                same(stats(B),peer,"peer");check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
                print("PASS EXACT NEAR-WAVE DRY QUARANTINE THEN REAL CONTACT")
                return
            end
            if not pending and SEED==8 then
                check(before[1]=="6","actual carried duck before dry legacy gate")
                petAction("Skill",Vector3.new(-94,9,0));same(stats(A),before,"pre-confirmation scoop")
                wait(.16)
                local fresh=E.read(A.p)
                check(fresh and fresh.supportKind=="deck","confirmed actual ground")
                petAction("Skill",Vector3.new(-94,9,0))
                check(A.p:GetAttribute("Flock")=="6,8","confirmed scoop restores normal play")
                same(stats(B),peer,"peer") ;print("PASS DRY ACTION GATE",SEED);return
            end
            pending=true
        else
            restore()
            check(SEED~=8,"correcting clean legacy deck failed")
            check((SEED<6 or pending) and math.abs(p.X)<.1 and math.abs(p.Z)<.1,"wrong fail-closed result")
            same(stats(A),before,"no denial grant",2,5)
            same(stats(B),peer,"peer")
            check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
            if SEED==5 then
                local w=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),4)
                check(w and math.abs(w-80)<30,"actual near crest at rejection")
            end
            print("PASS DRY GUARD",SEED,"local pending",pending)
            return
        end
    elseif pending then check(E.read(A.p)==nil,"stale flight confirmed without ground") end
end
restore()
error("invalid/pending never failed closed")
