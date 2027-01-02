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
-- Genuine current Outer supply; no fabricated player attributes or rewards.
local F=M.Ferry
local O=require("./OuterRescueRoute")
local S=server.cache.MapExpansionSession
local Cc,D=once("C"),once("D")
for _=1,150 do
    if geometry:GetAttribute("GeometryParts") and S.ready() and geometry:FindFirstChild(F.PlazaGateId) then break end
    step(1/30)
end
check(S.ready(),"actual map ready")
local outbound=assert(prompt(F.PlazaGateId))
local function enter(b)
    local old=snapshot(b)
    walk(b,F.PlazaX,F.PlazaZ);trigger(b,outbound)
    check(S.zone(b.p)=="outer" and held(b)=="","real free ferry, empty")
    unchanged(b,old)
end
local function rate(b,n)
    check(b.p:GetAttribute("DuckRefillSeconds")==n,"authoritative same-zone living supply rate "..n.." for "..b.p.Name)
end
local function bit(b,i) return b.p:GetAttribute("OuterTaken"):sub(i,i) end
local function count(b) local n=0;for _ in held(b):gmatch("[^,]+") do n+=1 end;return n end
local function leave(b) Players.PlayerRemoving:Fire(b.p);b.p.Parent=nil end
local function together(group,x,z,done)
    for _=1,6500 do
        local arrived=0
        for _,b in ipairs(group) do
            local at=b.r.Position;local dx,dz=x-at.X,z-at.Z
            local d=math.sqrt(dx*dx+dz*dz)
            if d<.06 then arrived+=1;b.r.AssemblyLinearVelocity=Vector3.zero
            else
                local go=math.min(d,18/30)
                b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
                b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
            end
        end
        step(1/30)
        if done and done() then return clock end
        if arrived==#group then
            if done then error("actual bank did not occur") end
            wait(.1);return clock
        end
    end
    error("real group route failed")
end
local first=O.Spots[1]
-- Site 1 is an actual non-Golden north site, so ordinary deadline remains
-- independently observable even while another timed Golden site is open.
check(first.lane==1,"calm north route")
local function capture(group)
    local before={}
    for _,b in ipairs(group) do
        before[b]=snapshot(b)
        check(held(b)=="" and bit(b,1)=="0","available private site")
        check(b.p:GetAttribute("Taken")==string.rep("2",#C.Spots),"retired ids inert")
    end
    together(group,0,322);together(group,first.x,first.z)
    for _,b in ipairs(group) do
        check(count(b)==1 and bit(b,1)=="2","one real private same-site capture")
        unchanged(b,before[b])
    end
    return before
end
local function bank(group,before)
    together(group,0,322);together(group,0,395)
    local at=together(group,0,420,function()
        for _,b in ipairs(group) do if b.p:GetAttribute("Saved")~=before[b][1]+1 then return false end end
        return true
    end)
    for _,b in ipairs(group) do
        b.r.AssemblyLinearVelocity=Vector3.zero
        local after=snapshot(b)
        check(held(b)=="" and bit(b,1)=="1","bank exact held release and personal cooldown")
        check(after[1]==before[b][1]+1 and after[2]==before[b][2]+1 and after[3]==before[b][3]+8 and after[4]==before[b][4]+1,"exact actual physical/credit/token receipt")
    end
    return at
end
local function untilClock(t) while clock<t do step(1/30) end end
local function deadline(b,at,duration)
    untilClock(at+duration-.15);check(bit(b,1)=="1","cannot refill before original receipt deadline")
    untilClock(at+duration+.15);check(bit(b,1)=="0","original receipt deadline restored")
end
local four={A,B,Cc,D}
for _,b in ipairs(four) do enter(b) end
wait(.2)
for _,b in ipairs(four) do rate(b,3.5) end
local old=capture(four)
local bankAt=bank(four,old)
local afterA=snapshot(A)
leave(Cc);leave(D);wait(.15);rate(A,5);rate(B,5)
check(bit(A,1)=="1" and bit(B,1)=="1","departures do not release banked sites")
leave(B);wait(.15);rate(A,7)
deadline(A,bankAt,3.5);unchanged(A,afterA)
-- A second fresh Outer participant changes only subsequent refill window.
local E2=once("E2");wait(.4);enter(E2);wait(.2);rate(A,5);rate(E2,5)
local two={A,E2}
old=capture(two);bankAt=bank(two,old)
afterA=snapshot(A);local afterE=snapshot(E2)
raw[E2.h].p.Health=0;wait(.2);rate(A,7)
check(bit(A,1)=="1","death cannot retime live player's existing cooldown")
unchanged(A,afterA);unchanged(E2,afterE)
leave(E2);wait(.1);rate(A,7)
deadline(A,bankAt,5);unchanged(A,afterA)
-- Solo now genuinely uses full seven-second deadline.
old=capture({A});bankAt=bank({A},old);afterA=snapshot(A)
deadline(A,bankAt,7);unchanged(A,afterA)
check(afterA[1]==3 and afterA[2]==3 and afterA[3]==64 and afterA[4]==3,"exact three real solo/player-group banks total")
print("PASS genuine four-to-two-to-solo Outer private same-site capture, exact banking, immutable 3.5/5/7 cooldowns, death/leave isolation")
