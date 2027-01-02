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
-- Same authentic authored support/accepted-movement helpers as original ferry.
local O=require("./OuterRescueRoute")
local P=require("./PetCatalog")
local function empty(b)
    check(held(b)=="" and b.p:GetAttribute("Saved")==0,"no pre-earned flock")
    check(b.p:GetAttribute("FirstRescueZone")=="outer","outer first route replicated")
    check(b.p:GetAttribute("Taken")==string.rep("2",#C.Spots),"all legacy ids inert")
end
for _,b in ipairs({A,B}) do
    empty(b)
    path(b,{{-32,-162},{-32,-20},{-8,-20},{0,0}})
    local old=snapshot(b)
    calm(4)
    for i,q in ipairs(L.FerryWaypoints) do
        if i==6 then calm(3) end
        walk(b,q.x,q.z)
        check(held(b)=="" and event(b,"Found")==0,"starter no actual capture")
    end
    unchanged(b,old)
    trigger(b,prompt("main1_ferry"))
    check(Transit.zone(b.p)=="outer","first free ferry travel")
    unchanged(b,old)
end
local a=O.Spots[1]
local baseA,baseB=snapshot(A),snapshot(B)
for _,b in ipairs({A,B}) do
    walk(b,0,315);walk(b,a.x,a.z)
    check(held(b)~="" and event(b,"Found")==1,"same real private Outer duck per player")
    local before=snapshot(b)
    walk(b,0,315);walk(b,0,420)
    check(held(b)=="" and event(b,"Home")==1 and b.p:GetAttribute("Saved")==1,"real Outer bank once")
    local after=snapshot(b)
    check(after[2]==before[2]+1 and after[3]==before[3]+P.RescueTokens,"real bank exact earned credits/tokens")
    wait(.2);unchanged(b,after)
end
local earned=snapshot(A)
walk(A,-22,420);trigger(A,prompt("outer_ferry_back"))
check(Transit.zone(A.p)=="starter" and held(A)=="","genuine return ferry")
unchanged(A,earned)
check(Transit.zone(B.p)=="outer","peer remained Outer")
local T=require("./FirstTrail")
local egg=P.Eggs[1].position
local pos=A.r.Position
local points=T.path(C,pos.X,pos.Z,egg.X,egg.Z,M)
path(A,points)
local before=petState[A.p.Name].tokens
context={player=A.p};Rep.Dock.PetAction:FireServer("Hatch","harbor");context=nil
wait(.8)
check(A.p:GetAttribute("HasPet")==true and petState[A.p.Name].tokens==before-P.Eggs[1].cost,"first real paid-in-earned-tokens hatch")
check(B.p:GetAttribute("HasPet")==false and petState[B.p.Name].tokens==baseB[3]+P.RescueTokens,"private hatch isolated")
print("PASS actual two-player outer-first path, free ferry both ways, real personal pickup/bank reward, actual first hatch")
