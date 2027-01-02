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
local trailScript=runScript("FirstTrailClient",{player=A.p})
local function objective(expected)
    wait(.3)
    local trail=assert(workspace:FindFirstChild("FirstTrail"))
    check(trail:GetAttribute("Objective")==expected,"actual server-driven trail expected "..expected.." got "..tostring(trail:GetAttribute("Objective")))
    for _,q in ipairs(trail:GetChildren()) do
        if q.Transparency<1 and q.Size.Y<1 then
            local x,z=q.Position.X,q.Position.Z
            check(M.onWalkable(Transit.zone(A.p),x,z),"actual trail arrow over unsupported deck")
            local hit=methods.Raycast(workspace,Vector3.new(x,10,z),Vector3.new(0,-8,0),
                {FilterDescendantsInstances={haul,geometry}})
            check(hit and math.abs(hit.Position.Y-6)<.02,"visible arrow over missing actual support")
        end
    end
end
objective("ferry")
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
    if b==A then
        trigger(b,prompt("main1_ferry"))
        check(Transit.zone(b.p)=="outer","first free ferry travel")
    else
        path(b,{{-5,110},{0,111},{0,128}})
        check(Transit.zone(b.p)=="outer" and math.abs(b.r.Position.Z-128)<.1,"actual walk seam, no prompt/teleport")
        path(b,{{0,180},{0,218},{-12,230},{-12,300},{12,300},{12,322},{0,380},{0,420}})
        -- This path is a transit proof, avoid passing any actual pickup radius.
        check(held(b)=="" and event(b,"Found")==0,"walking seam route did not collect")
    end
    unchanged(b,old)
    if b==A then objective("duck") end
end
local a=O.Spots[1]
local baseA,baseB=snapshot(A),snapshot(B)
for _,b in ipairs({A,B}) do
    walk(b,0,315);walk(b,a.x,a.z)
    check(held(b)~="" and event(b,"Found")==1,"same real private Outer duck per player")
    if b==A then objective("bank") end
    local before=snapshot(b)
    walk(b,0,315);walk(b,0,420)
    check(held(b)=="" and event(b,"Home")==1 and b.p:GetAttribute("Saved")==1,"real Outer bank once")
    local after=snapshot(b)
    check(after[2]==before[2]+1 and after[3]==before[3]+P.RescueTokens,"real bank exact earned credits/tokens")
    wait(.2);unchanged(b,after)
    if b==A then objective("return") end
end
local earned=snapshot(A)
walk(A,-22,420);trigger(A,prompt("outer_ferry_back"))
check(Transit.zone(A.p)=="starter" and held(A)=="","genuine return ferry")
unchanged(A,earned)
objective("egg")
check(Transit.zone(B.p)=="outer","peer remained Outer")
local T=require("./FirstTrail")
local egg=P.Eggs[1].position
local pos=A.r.Position
local points=T.path(C,pos.X,pos.Z,egg.X,egg.Z,M)
path(A,points)
local before=petState[A.p.Name].tokens
context={player=A.p};Rep.Dock.PetAction:FireServer("Hatch","harbor");context=nil
wait(.8)
check(not workspace:FindFirstChild("FirstTrail"),"actual earned hatch removes guide")
check(A.p:GetAttribute("HasPet")==true and petState[A.p.Name].tokens==before-P.Eggs[1].cost,"first real paid-in-earned-tokens hatch")
check(B.p:GetAttribute("HasPet")==false and petState[B.p.Name].tokens==baseB[3]+P.RescueTokens,"private hatch isolated")
print("PASS actual two-player outer-first path, free ferry and physical seam, supported guide, real private pickup/bank and actual first hatch")
-- Genuine scheduled Golden rescue on a calm authored outer route, no clock warp.
local epoch=Rep.Dock:GetAttribute("Epoch")
local rel=workspace:GetServerTimeNow()-epoch
local k=math.max(0,math.ceil((rel+2-C.GoldFirst)/C.GoldEvery))
local gid,number,when,site
for n=k,k+7 do
    local at=C.GoldFirst+n*C.GoldEvery
    local id,_,seq=O.golden(at)
    local q=O.All.Spots[id]
    if q.lane~=3 then gid,number,when,site=id,seq,at,q;break end
end
check(gid and site and site.lane~=3,"a real calm Golden site")
wait(when+1-(workspace:GetServerTimeNow()-epoch))
local prior=snapshot(B)
local waypoint=if site.lane==1 then {0,322} elseif site.lane==2 then {98,420} else {-98,420}
walk(B,waypoint[1],waypoint[2]);walk(B,site.x,site.z)
local localId=gid-O.StartId
check(B.p:GetAttribute("OuterTaken"):sub(localId,localId)=="2" and B.p:GetAttribute("GoldDone")==number,"actual current scheduled Golden capture")
check(A.p:GetAttribute("GoldDone")==0 and B.p:GetAttribute("GoldAlbum"):sub(site.kind,site.kind)=="0","private Golden physical capture not banked")
local n=0
for _ in held(B):gmatch("[^,]+") do n+=1 end
check(n>0 and n<=30,"genuine held flock")
walk(B,waypoint[1],waypoint[2]);walk(B,0,420)
local after=snapshot(B)
check(B.p:GetAttribute("GoldAlbum"):sub(site.kind,site.kind)=="1","actual Golden album committed only on bank")
check(after[1]==prior[1]+n and after[2]==prior[2]+n and after[3]==prior[3]+P.RescueTokens*n and after[4]==prior[4]+1,"actual Golden bank physical/credit/token separation")
wait(.3);unchanged(B,after)
print("PASS actual scheduled Outer Golden capture, private album and exact bank once",localId,number,n)
