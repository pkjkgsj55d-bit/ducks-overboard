-- Actual exported starter geometry + real Dock/MapTransit. No teleport,
-- movement grant, fake receipt, or synthetic profile in this fixture.
local A,B=once("A"),once("B")
local L=M.RescueCells
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
local Transit=server.cache.MapExpansionSession
local E=server.cache.AcceptedMovementEvidence
local geometry=workspace.MapExpansionPreview
local function prompt(id)
    for _,q in ipairs(geometry[id]:GetDescendants()) do if q:IsA("ProximityPrompt") then return q end end
end
local function trigger(b,pr)
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.8)
end
local function walk(b,x,z)
    for _=1,6500 do
        local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
        if d<.06 then wait(.1);local e=E.read(b.p);check(e and e.supported and e.supportKind=="deck","accepted dry endpoint "..x..","..z);return end
        local go=math.min(d,18/30)
        b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
        step(1/30)
    end
    error("actual path failed "..x..","..z)
end
local function path(b,points) for _,q in ipairs(points) do walk(b,q[1],q[2]) end end
local function event(b,name) local n=0;for _,q in ipairs(events) do if q.to==b.p.Name and q[1]==name then n+=1 end end;return n end
local function calm(lane)
    for _=1,1800 do
        local t=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
        local w,eta=C.wave(t,lane)
        if not w and eta>=9 then return end
        step(1/30)
    end
    error("no normal calm interval")
end
local function snapshot(b) return {b.p:GetAttribute("Saved"),petState[b.p.Name].creditedDucks,petState[b.p.Name].tokens,event(b,"Home")} end
local function unchanged(b,old)
    local now=snapshot(b);for i=1,#old do check(old[i]==now[i],"transit produced a receipt or payout "..i) end
end
local function held(b) return b.p:GetAttribute("Flock") or "" end
local O=require("./OuterRescueRoute")
local function enterOuter(b)
    path(b,{{-32,-162},{-32,-20},{-8,-20},{0,0}})
    local old=snapshot(b);calm(4)
    for i,q in ipairs(L.FerryWaypoints) do if i==6 then calm(3) end;walk(b,q.x,q.z) end
    trigger(b,prompt("main1_ferry"))
    check(Transit.zone(b.p)=="outer" and held(b)=="","genuine free arrival")
    unchanged(b,old)
end
enterOuter(A);enterOuter(B)
local function pairWalk(x,z)
    for _=1,6500 do
        local arrived=0
        for _,b in ipairs({A,B}) do
            local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
            local travel=math.min(d,18/30)
            if d<=.06 then arrived+=1;b.r.AssemblyLinearVelocity=Vector3.zero
            else
                b.r.CFrame=CFrame.new(at.X+dx/d*travel,9,at.Z+dz/d*travel)
                b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
            end
        end
        step(1/30)
        if arrived==2 then wait(.1);return end
    end
    error("paired actual walk failed")
end
local function count(b) local n=0;for _ in held(b):gmatch("[^,]+") do n+=1 end;return n end
local function scoop()
    pairWalk(0,322)
    for i=1,3 do local q=O.Spots[i];pairWalk(q.x,q.z) end
    pairWalk(0,322);pairWalk(0,395)
    check(count(A)>=3 and count(B)==count(A),"both real equivalent Outer flocks")
    return count(A)
end
local function lastHome(b)
    for i=#events,1,-1 do local q=events[i];if q.to==b.p.Name and q[1]=="Home" then return q[2],q[3] end end
end
local n=scoop()
pairWalk(0,420)
for _,b in ipairs({A,B}) do
    local saved,credits,tokens,home=table.unpack(snapshot(b))
    local physical,xp=lastHome(b)
    check(saved==n and credits==n and tokens==40+8*n and home==1 and physical==n,"one exact paired physical bank")
    check(event(b,"Buddy")==1 and b.p:GetAttribute("Score")==xp+C.Orders[1].reward+C.BuddyStars,"one genuine paired XP-only receipt")
end
wait(.3);check(event(A,"Buddy")==1 and event(B,"Buddy")==1,"no replay")
wait(12)
n=scoop()
local t0=workspace:GetServerTimeNow()
walk(A,0,420)
local aBank=workspace:GetServerTimeNow()
walk(A,-22,420);trigger(A,prompt("outer_ferry_back"))
check(Transit.zone(A.p)=="starter" and Transit.zone(B.p)=="outer","genuine peer left Outer after solo bank")
walk(B,0,420)
check(workspace:GetServerTimeNow()-aBank<=C.BuddyWindow,"paired window still open in actual clock")
check(event(A,"Buddy")==1 and event(B,"Buddy")==1,"departed prior partner cannot award cross-zone")
local afterA,afterB=snapshot(A),snapshot(B)
check(afterA[1]==afterB[1] and afterA[2]==afterB[2] and afterA[3]==afterB[3],"both real physical banks, no bonus currency")
wait(.4);unchanged(A,afterA);unchanged(B,afterB)
print("PASS real paired Outer flock bank +3 XP each once, exact token/credit separation, actual peer transit within window denies cross-zone/stale partner")
