-- Actual current generated Harbor, Dock, profiles, portal, course and epoch.
-- The runner changes only GetServerTimeNow's origin before server startup.
local function eq(a,b,label) check(a==b,label..": "..tostring(a).." ~= "..tostring(b)) end
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
math.randomseed(SEED)
check(workspace:GetServerTimeNow()>=1800000000,"native-scale absolute timestamp")
serve("SecretObbyCourse")
local Gate,O=server.cache.SecretObbySession,server.cache.SecretObby
local Transit=server.cache.MapExpansionSession
local Pet=server.cache.PetService
local course=assert(workspace:FindFirstChild("SecretTideSteps"))
local entry,exit
for _,p in ipairs(course:GetDescendants()) do
    if p:IsA("ProximityPrompt") then
        if p.ActionText=="Investigate" then entry=p
        elseif p.ActionText=="Return to harbor" then exit=p end
    end
end
check(entry and exit,"genuine course entry and exit prompts")
local A,B=once("A"),once("B")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
wait(.8)
local function walk(b,x,z,foot)
    for _=1,7000 do
        local at=b.r.Position
        if foot and at.X<700 then return end
        local dx,dz=x-at.X,z-at.Z
        local d=math.sqrt(dx*dx+dz*dz)
        if d<.06 then b.r.AssemblyLinearVelocity=Vector3.zero;wait(.1); return end
        local go=math.min(d,17/30)
        local nx,nz=at.X+dx/d*go,at.Z+dz/d*go
        b.r.CFrame=CFrame.new(nx,(if foot then foot(nx,nz) else 6)+3,nz)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*17,0,dz/d*17)
        step(1/30)
    end
    error("actual movement did not arrive "..x..","..z.." from "..b.r.Position.X..","..b.r.Position.Z.." cp "..tostring(b.p:GetAttribute("SecretObbyCheckpoint")))
end
local function path(b,points)
    for _,q in ipairs(points) do walk(b,q[1],q[2]) end
end
local function bankRoute(b)
    path(b,{{-32,-162},{-32,-20},{-8,-20},{0,0}})
end
bankRoute(A);bankRoute(B)
local function trigger(b,prompt)
    context={player=b.p};prompt.Triggered:Fire(b.p);context=nil
end
local function credits(b) return petState[b.p.Name].creditedDucks end
local function ledger(b)
    return {credits(b),petState[b.p.Name].lifetimeCreditedDucks,
        petState[b.p.Name].tokens,b.p:GetAttribute("Saved"),b.p:GetAttribute("Score"),Rep.Dock:GetAttribute("Tally")}
end
local function sameLedger(b,before,delta)
    local now=ledger(b)
    eq(now[1],before[1]+delta,"wallet credit")
    eq(now[2],before[2]+delta,"lifetime credit")
    for i=3,6 do eq(now[i],before[i],"unrelated ledger "..i) end
end
local function approach(b)
    walk(b,13.6,13.6)
    local e=server.cache.AcceptedMovementEvidence.read(b.p)
    check(e and e.supported and e.supportKind=="deck" and e.zone=="starter","genuine harbor entry position")
end
local function enter(b)
    trigger(b,entry);wait(.1)
    local r=Gate.get(b.p)
    check(r and b.p:GetAttribute("SecretObbyActive")==true and b.r.Position.X>700,"actual epoch course entry")
    check(r.run.lastTime>=1800000000 and r.run.checkpoint==1,"absolute epoch initialized")
    return r
end
local function foot(x,z)
    for _,p in ipairs(O.Pads) do
        if math.abs(x-p.x)<=p.w/2 and math.abs(z-p.z)<=p.d/2 then return p.y end
    end
    return 83.5
end
local function progress(b,first,last)
    for i=first,last do
        local q=O.Pads[i];walk(b,q.x,q.z,foot)
        if i<#O.Pads then eq(b.p:GetAttribute("SecretObbyCheckpoint"),i,"actual numbered pad "..i) end
    end
end
local function finish(b)
    wait(.9)
    check(not Gate.get(b.p) and b.p:GetAttribute("SecretObbyActive")==false,"clean return session")
    check(math.abs(b.r.Position.X)<3 and math.abs(b.r.Position.Z)<3 and Transit.zone(b.p)=="starter","safe actual return")
    check(server.cache.AcceptedMovementEvidence.read(b.p)~=nil,"fresh movement after return")
end
-- Starter is intentionally pickup-free. Genuine Outer flock cannot use
-- the Starter obby prompt or board the return ferry before banking.
local geometry=workspace.MapExpansionPreview
local function ferryPrompt(id)
    for _,q in ipairs(geometry[id]:GetDescendants()) do if q:IsA("ProximityPrompt") then return q end end
end
local function calm(lane)
    for _=1,1800 do
        local d,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),lane)
        if not d and eta>=9 then return end;step(1/30)
    end
    error("no calm route")
end
check(B.p:GetAttribute("Taken")==string.rep("2",#C.Spots),"retired Starter ids inert")
calm(4)
for i,q in ipairs(M.RescueCells.FerryWaypoints) do if i==6 then calm(3) end;walk(B,q.x,q.z) end
trigger(B,ferryPrompt("main1_ferry"));wait(.8)
check(Transit.zone(B.p)=="outer","actual ferry")
walk(B,0,315);local first=require("./OuterRescueRoute").Spots[1];walk(B,first.x,first.z)
check(#(B.p:GetAttribute("Flock") or "")>0,"genuine peer Outer pickup")
local beforeCarry=ledger(B)
trigger(B,entry);wait(.1)
check(not Gate.get(B.p) and #B.p:GetAttribute("Flock")>0,"actual Outer carrying peer wrong-zone obby denied")
sameLedger(B,beforeCarry,0)
walk(B,0,315);walk(B,0,420);wait(.5)
check(#(B.p:GetAttribute("Flock") or "")==0 and B.p:GetAttribute("Saved")==1,"genuine peer Outer bank")
walk(B,-22,420);trigger(B,ferryPrompt("outer_ferry_back"));wait(.8)
check(Transit.zone(B.p)=="starter","actual return after bank")
check(math.abs(B.r.Position.X-M.Ferry.PlazaArrival.x)<.2 and math.abs(B.r.Position.Z-M.Ferry.PlazaArrival.z)<.2,"actual new receipt return on plaza")
local route=require("./FirstTrail").path(C,B.r.Position.X,B.r.Position.Z,0,0,M)
path(B,route) -- actual preserved dry spine back to the independently tested obby

-- Three consecutive paid laps, no cooldown, plus checkpoint/fall/warp denial.
local originalA=ledger(A)
local originalB=ledger(B)
local receipts={}
local previousReceipt
trigger(A,entry);wait(.1)
check(not Gate.get(A.p),"distant prompt denied")
for lap=1,3 do
    approach(A)
    local before=ledger(A)
    local run=enter(A)
    check(not receipts[run.run.id],"new server-generated receipt")
    receipts[run.run.id]=true
    if previousReceipt then
        -- Even in a fresh active run a previously paid server receipt
        -- must not add currency again. No reward is fabricated in setup.
        Pet.grantObbyCredits(A.p,previousReceipt,350)
        sameLedger(A,before,0)
    end
    trigger(A,entry);wait(.1);eq(Gate.get(A.p),run,"duplicate prompt keeps same run")
    if lap==1 then
        progress(A,2,2)
        local q=O.Pads[2]
        A.r.CFrame=CFrame.new(q.x,60,q.z);wait(.15)
        eq(run.run.checkpoint,2,"fall preserves checkpoint")
        check(math.abs(A.r.Position.X-q.x)<.05 and A.r.Position.Y>80,"fall resets to pad 2")
        local dest=O.Pads[#O.Pads]
        A.r.CFrame=CFrame.new(dest.x,dest.y+3,dest.z);wait(.15)
        eq(run.run.checkpoint,2,"warp cannot skip")
        check(math.abs(A.r.Position.X-q.x)<.05,"warp resets to pad 2")
        sameLedger(A,before,0)
        progress(A,3,#O.Pads)
    else progress(A,2,#O.Pads) end
    finish(A)
    sameLedger(A,before,350);sameLedger(B,originalB,0)
    -- A stale finish or spoofed server receipt outside the course cannot pay.
    check(Pet.grantObbyCredits(A.p,run.run.id,350)==false,"returned run replay denied")
    sameLedger(A,before,350)
    previousReceipt=run.run.id
    print("EPOCH REPEAT",lap,credits(A),run.run.lastTime)
end
sameLedger(A,originalA,1050)
-- Real concurrent runs: A exits early; B earns exactly one independently.
approach(A);approach(B)
local a,b=ledger(A),ledger(B)
local ra,rb=enter(A),enter(B)
check(ra~=rb and ra.run.id~=rb.run.id,"independent peer run ids")
trigger(A,exit);finish(A)
sameLedger(A,a,0)
check(Gate.get(B.p)==rb and B.r.Position.X>700,"peer unaffected by exit")
progress(B,2,#O.Pads);finish(B)
sameLedger(B,b,350);sameLedger(A,a,0)
-- Real departure midway releases the session and cannot synthesize completion.
approach(B);local final=ledger(B);enter(B);sameLedger(B,final,0)
Players.PlayerRemoving:Fire(B.p);B.p.Parent=nil;wait(.5)
check(not Gate.get(B.p),"departure clears private session")
check(not Gate.shouldSuspendHarbor(A.p),"peer not suspended")
sameLedger(A,a,0)
print("PASS actual 1.8e9 epoch entry, 3 repeat 350 laps, pad/fall/warp/duplicate denial, peer/early exit/return/departure ledgers")

