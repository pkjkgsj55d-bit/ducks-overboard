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
-- Actual near-spawn prompt, accepted movement, private transit and return.
local F=M.Ferry
local T=require("./FirstTrail")
local O=require("./OuterRescueRoute")
local P=require("./PetCatalog")
local S=server.cache.MapExpansionSession
for _=1,150 do
    if geometry:GetAttribute("GeometryParts") and S.ready() and geometry:FindFirstChild(F.PlazaGateId) then break end
    step(1/30)
end
check(geometry:GetAttribute("GeometryParts") and S.ready(),"actual geometry and private transit ready")
local plaza=assert(prompt(F.PlazaGateId))
local ret=assert(prompt(F.ReturnGateId))
local south=assert(prompt(F.SouthGateId))
for _,q in ipairs({plaza,ret,south}) do
    check(q.Enabled and q.MaxActivationDistance==12 and q.HoldDuration==.3 and not q.RequiresLineOfSight,"actual enabled accessible free prompt")
end
check(plaza.ObjectText=="FREE FERRY TO OUTER" and ret.ObjectText=="FREE RETURN TO EGG MARKET","actual precise prompt names")
local function support(x,z,zone)
    local root=if zone=="starter" then haul else geometry.outer
    local hit=methods.Raycast(workspace,Vector3.new(x,10,z),Vector3.new(0,-8,0),{FilterDescendantsInstances={root}})
    check(hit and math.abs(hit.Position.Y-6)<.02 and M.onWalkable(zone,x,z),"actual path support "..zone.." "..x..","..z)
end
local route=T.path(C,0,M.Hub.spawn.z,F.PlazaX,F.PlazaZ,M)
check(#route==2,"new first route straight on plaza")
local d=math.sqrt((F.PlazaX)^2+(F.PlazaZ-M.Hub.spawn.z)^2)
check(d<32 and d>30,"primary ferry distance only ~31 studs")
for j=0,math.ceil(d*4) do
    local f=j/math.ceil(d*4);local x,z=F.PlazaX*f,M.Hub.spawn.z+(F.PlazaZ-M.Hub.spawn.z)*f
    for _,offset in ipairs({-2,0,2}) do support(x+offset,z,"starter");support(x,z+offset,"starter") end
end
check(M.firstStarterSupport(F.PlazaArrival.x,F.PlazaArrival.z),"return remains inside existing authorized plaza support")
support(F.PlazaArrival.x,F.PlazaArrival.z,"starter")
-- Every added part is decorative. No physical overlap with respawn or egg corridor.
local gate=geometry[F.PlazaGateId]
for _,q in ipairs(gate:GetDescendants()) do
    if q:IsA("BasePart") then
        check(not q.CanCollide and not q.CanTouch and not q.CanQuery,"ferry art cannot alter support or authority")
        if q.Transparency<1 then check((q.Position.X)^2+(q.Position.Z-M.Hub.spawn.z)^2>12^2,"spawn envelope visually clear") end
        if q.Position.Y<14 and q.Transparency<1 then check(q.Position.Z+q.Size.Z/2<M.Hub.spawn.z-3,"egg approach unobstructed") end
    end
end
local guide=runScript("FirstTrailClient",{player=A.p})
local look=runScript("Lookout",{player=A.p})
local gui=assert(A.p.PlayerGui:FindFirstChild("Lookout"))
setSize(gui,844,390);wait(.3)
local function hud(text)
    for _,q in ipairs(gui:GetDescendants()) do if q:IsA("TextLabel") and q.Text==text then return end end
    error("missing actual HUD "..text)
end
local function objective(expected)
    wait(.3)
    local trail=assert(workspace:FindFirstChild("FirstTrail"))
    check(trail:GetAttribute("Objective")==expected,"server-driven guide "..expected)
    for _,q in ipairs(trail:GetChildren()) do
        if q.Transparency<1 and q.Size.Y<1 then support(q.Position.X,q.Position.Z,S.zone(A.p)) end
    end
end
local before=snapshot(A);local peer=snapshot(B)
objective("ferry");hud("Free ferry beside the spawn plaza")
trigger(A,plaza);check(S.zone(A.p)=="starter","far prompt denied");unchanged(A,before)
trigger(A,ret);check(S.zone(A.p)=="starter","wrong-zone prompt denied");unchanged(A,before)
-- A raw body at gate before a single accepted sample cannot authorize it.
local origin=A.r.CFrame
A.r.CFrame=CFrame.new(F.PlazaX,9,F.PlazaZ)
context={player=A.p};plaza.Triggered:Fire(A.p);context=nil
A.r.CFrame=origin;wait(.3)
check(S.zone(A.p)=="starter","unaccepted raw pose cannot use prompt");unchanged(A,before)
walk(A,F.PlazaX,F.PlazaZ);objective("ferry");hud("Use the Travel prompt")
local gen=S.snapshot(A.p).generation
trigger(A,plaza)
check(S.zone(A.p)=="outer" and S.snapshot(A.p).generation==gen+1,"one genuine explicit near-spawn travel")
check(S.zone(B.p)=="starter","peer independent");unchanged(A,before);unchanged(B,peer)
objective("duck")
-- No duplicate/stale outbound prompt from the new zone.
trigger(A,plaza);check(S.zone(A.p)=="outer" and S.snapshot(A.p).generation==gen+1,"old outbound stale/wrong-zone denied")
unchanged(A,before)
local first=O.Spots[1]
walk(A,0,315);walk(A,first.x,first.z)
check(held(A)~="" and event(A,"Found")==1,"actual first Outer physical rescue")
objective("bank")
-- Arrive at real return prompt outside bank ring carrying a real duck.
walk(A,0,365);walk(A,-25,380);walk(A,-25,420)
check(held(A)~="" and event(A,"Home")==0,"no accidental bank on approach")
local carrying=held(A);local heldLedger=snapshot(A)
trigger(A,ret)
check(S.zone(A.p)=="outer" and held(A)==carrying,"actual carried flock denies return")
unchanged(A,heldLedger)
walk(A,0,420)
local bank=snapshot(A)
check(bank[1]==before[1]+1 and bank[2]==before[2]+1 and bank[3]==before[3]+P.RescueTokens and bank[4]==before[4]+1,"actual first bank exactly once")
objective("return");hud("Follow arrows to the FREE RETURN gate")
walk(A,F.ReturnX,F.ReturnZ)
objective("return");hud("Use the Travel prompt")
trigger(A,ret)
check(S.zone(A.p)=="starter" and math.abs(A.r.Position.X-F.PlazaArrival.x)<.2 and math.abs(A.r.Position.Z-F.PlazaArrival.z)<.2,"return arrives safely near spawn/eggs")
local e=E.read(A.p)
check(e and e.supported and e.supportKind=="deck" and e.zone=="starter","real fresh accepted support after return")
check(event(A,"Splash")==0 and event(A,"Wave")==0,"no first-route falls or forced correction")
unchanged(A,bank);unchanged(B,peer);objective("egg")
local pos=A.r.Position;local egg=P.Eggs[1].position
local points=T.path(C,pos.X,pos.Z,egg.X,egg.Z,M)
local length=0
for i=2,#points do local a,b=points[i-1],points[i];length+=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2) end
check(length<=107,"short broad egg route (actual east promenade + final egg turn)")
path(A,points);objective("egg");hud("Companions \u{2192} Eggs \u{2192} Harbor Egg")
context={player=A.p};Rep.Dock.PetAction:FireServer("Hatch","harbor");context=nil;wait(.8)
check(A.p:GetAttribute("HasPet")==true and petState[A.p.Name].tokens==bank[3]-P.Eggs[1].cost,"actual first hatch exact debit")
check(not workspace:FindFirstChild("FirstTrail"),"earned guide cleanup")
unchanged(B,peer)
-- Other return/recovery semantics and optional South gate remained exact.
check(M.arrival("starter").x==0 and M.arrival("starter").z==0 and M.onLink("starter",0,123),"ordinary recovery + walking seam retained")
print("PASS actual near-spawn straight ferry/first rescue/bank/return supported prompt and egg route",d,length)
