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
-- Actual current reverse carried walking seam (not ferry), then bank and
-- successful empty reverse crossing; no modified runtime or synthetic receipt.
local F=M.Ferry
local O=require("./OuterRescueRoute")
local S=server.cache.MapExpansionSession
for _=1,150 do
    if geometry:GetAttribute("GeometryParts") and S.ready() and geometry:FindFirstChild(F.PlazaGateId) then break end
    step(1/30)
end
check(S.ready(),"actual map ready")
local before=snapshot(A);local peer=snapshot(B);local peerPos=B.r.Position
walk(A,F.PlazaX,F.PlazaZ);trigger(A,assert(prompt(F.PlazaGateId)))
check(S.zone(A.p)=="outer","real free outbound")
unchanged(A,before);unchanged(B,peer)
local function count(b) local n=0;for _ in held(b):gmatch("[^,]+") do n+=1 end;return n end
-- Pick a real north bird near the physical walking connection.
walk(A,12,322);walk(A,12,250)
local target=O.Spots[3];walk(A,target.x,target.z)
check(count(A)>0 and A.p:GetAttribute("OuterTaken"):sub(3,3)=="2","real north pickup")
local acquired=count(A)
walk(A,5.5,150);walk(A,5.5,126)
local carrier=held(A);local carried=count(A);local gen=S.snapshot(A.p).generation
check(carried>=acquired and carried>0,"actual held flock on Outer side")
local old=snapshot(A);local loss=event(A,"Splash");local wave=event(A,"Wave")
-- Try the same real supported line repeatedly; authoritative seam policy
-- must hold the player on the source side, not teleport or lose their flock.
for _=1,24 do
    local at=A.r.Position
    local z=math.max(121,at.Z-.55)
    A.r.CFrame=CFrame.new(5.5,9,z)
    A.r.AssemblyLinearVelocity=Vector3.new(0,0,-16.5)
    step(1/30)
end
wait(.15)
check(S.zone(A.p)=="outer" and S.snapshot(A.p).generation==gen,"carried reverse crossing blocked, same generation")
check(A.r.Position.Z>=M.Link.seamZ and A.r.Position.Z<M.Link.seamZ+3,"actual body held at source seam")
check(held(A)==carrier and event(A,"Splash")==loss and event(A,"Wave")==wave,"no flock scatter/reset or wave on denied walk")
unchanged(A,old);unchanged(B,peer)
check(A.p:GetAttribute("MapTransitMessage")=="Bank your flock before crossing the boardwalk.","truthful bank-first rejection")
-- Real walk back to the bank; allow any naturally acquired additional birds
-- on this valid path, then assert exact physical/token/credit bank from the
-- actual held projection at its rim.
path(A,{{5.5,180},{-12,250},{12,300},{12,322},{0,395}})
local n=count(A)
check(n>=carried and n>0,"real retained flock reaches bank rim")
local pre=snapshot(A);walk(A,0,420)
local bank=snapshot(A)
check(held(A)=="" and bank[1]==pre[1]+n and bank[2]==pre[2]+n and bank[3]==pre[3]+8*n and bank[4]==pre[4]+1,"actual bank precisely pays held physical flock once")
-- Return via authored dry route avoiding every actual pickup circle.
path(A,{{12,322},{12,250},{-12,245},{-5.5,180},{-5.5,128}})
check(held(A)=="" and S.zone(A.p)=="outer","empty real source-side approach")
unchanged(A,bank)
gen=S.snapshot(A.p).generation
walk(A,-5.5,121)
check(S.zone(A.p)=="starter" and S.snapshot(A.p).generation==gen+1,"one real reverse walking transition")
check(math.abs(A.r.Position.X+5.5)<.1 and math.abs(A.r.Position.Z-121)<.1,"physical endpoint unchanged by transit, no teleport")
local accepted=E.read(A.p)
check(accepted and accepted.zone=="starter" and accepted.supported and accepted.supportKind=="deck","fresh actual supported source-side evidence")
unchanged(A,bank);unchanged(B,peer)
check((B.r.Position-peerPos).Magnitude<.1 and S.zone(B.p)=="starter","independent peer untouched")
print("PASS actual carried Outer reverse walking seam denial, real bank and empty reverse walk, exact generation/no teleport/no payout")
