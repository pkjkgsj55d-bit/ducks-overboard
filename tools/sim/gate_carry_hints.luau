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
-- Actual generated gate instances and local script; mock shares world objects,
-- so peer attribute isolation is tested, not native replication rendering.
local F=M.Ferry
local O=require("./OuterRescueRoute")
local S=server.cache.MapExpansionSession
for _=1,150 do
    if geometry:GetAttribute("GeometryParts") and S.ready() and geometry:FindFirstChild(F.PlazaGateId) then break end
    step(1/30)
end
check(S.ready(),"actual map ready")
local prompts,original={},{}
for _,g in ipairs(M.Gates) do
    local q=assert(prompt(g.id));prompts[g.id]=q
    original[q]={text=q.ActionText,enabled=q.Enabled,range=q.MaxActivationDistance,hold=q.HoldDuration}
    check(q.Enabled and (q.ActionText=="Travel" or q.ActionText=="Travel (or walk through)"),"actual original server prompt")
end
local unrelated=Instance.new("ProximityPrompt");unrelated.Name="VerifiedTransit";unrelated.ActionText="Unrelated action";unrelated.Parent=haul
local function labels(carrying)
    for id,q in pairs(prompts) do
        local start=original[q]
        check(q.ActionText==(if carrying then "Bank your ducks first" else start.text),"exact local hint state "..id)
        check(q.Enabled==start.enabled and q.MaxActivationDistance==start.range and q.HoldDuration==start.hold,"never changes authority/activation "..id)
    end
    check(unrelated.ActionText=="Unrelated action","unrelated prompt untouched")
end
local hint=runScript("GateHints",{player=A.p})
wait(.3);labels(false)
local function enter(b)
    walk(b,F.PlazaX,F.PlazaZ);trigger(b,prompts[F.PlazaGateId])
    check(S.zone(b.p)=="outer","actual free ferry")
end
local function capture(b)
    walk(b,0,315);local q=O.Spots[1];walk(b,q.x,q.z)
    check(held(b)~="" and event(b,"Found")==1,"genuine private pickup")
end
-- Peer actually collects while the local owner stays empty.
enter(B);capture(B);wait(.3);labels(false)
enter(A);capture(A);wait(.3);labels(true)
-- Peer banking cannot change the local player's carrying hint.
walk(B,0,315);walk(B,0,420);wait(.3)
check(held(B)=="","peer bank");labels(true)
-- Genuine carried return still denied by real authoritative server.
walk(A,0,365);walk(A,-25,380);walk(A,-25,420)
local old=snapshot(A)
trigger(A,prompts[F.ReturnGateId]);check(S.zone(A.p)=="outer" and held(A)~="","real carried return denied")
unchanged(A,old);labels(true)
walk(A,0,420);wait(.3);check(held(A)=="","actual local bank");labels(false)
-- Subsequent pickup activates, Destroying restores all exact labels and
-- detaches both own-attribute and periodic-stream callbacks.
wait(12);walk(A,0,315);local a=O.Spots[1];walk(A,a.x,a.z)
check(held(A)~="","second genuine pickup");labels(true)
local before=#Run.Heartbeat.list
hint.Destroying:Fire();wait(.3);labels(false)
check(#Run.Heartbeat.list==before-1,"no retained heartbeat callback")
-- All genuine server authority checks are complete. The strict fake shares
-- server and client Instances, so detaching a prompt while the fake server
-- still runs would intentionally revoke authoritative map readiness/return
-- players. For this distinct local-replica lifecycle phase, stop only the
-- fake server callbacks, keep the real authored prompt Instances and the
-- actually earned held projection, then exercise native-like stream changes.
for _,c in ipairs(table.clone(Run.Heartbeat.list)) do c:Disconnect() end
table.clear(queue) -- stop scheduled fake server loops too, after all authority tests
local hint2=runScript("GateHints",{player=A.p});wait(.3);labels(true)
local q=prompts[F.SouthGateId];local anchor=q.Parent
q.Parent=nil;wait(.3);check(q.ActionText==original[q].text,"local stream-out restores original")
q.Parent=anchor;wait(.3);labels(true)
local g=geometry[F.PlazaGateId]
g.Parent=nil;wait(.3);check(prompts[F.PlazaGateId].ActionText==original[prompts[F.PlazaGateId]].text,"local model stream-out restores original")
g.Parent=geometry;wait(.3);labels(true)
geometry.Parent=nil;wait(.3);labels(false)
geometry.Parent=workspace;wait(.3);labels(true)
hint2.Destroying:Fire();wait(.3);labels(false)
check(#Run.Heartbeat.list==0,"no local callback retained")
A.p:SetAttribute("Flock","");wait(.3);labels(false)
unrelated:Destroy()
print("PASS local exact gate carry hints all authored gates, real own/peer flocks, real return denial, isolated stream-out/in/root replacement/cleanup")
