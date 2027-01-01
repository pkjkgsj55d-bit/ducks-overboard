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
-- Direct actual rectangular support throughout the new walkway.
local group=haul.FerryBypass
local solids=0
for _,p in ipairs(group:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide and p.CanQuery then solids+=1 end end
check(solids==6,"six actual collidable walkway rectangles")
for _,r in ipairs(L.FerryWalks) do
    for x=r.x-r.w/2,r.x+r.w/2,1 do
        for z=r.z-r.d/2,r.z+r.d/2,1 do
            local hit=methods.Raycast(workspace,Vector3.new(x,10,z),Vector3.new(0,-8,0),{FilterDescendantsInstances={group}})
            check(hit and math.abs(hit.Position.Y-6)<.02,"actual dry support "..x..","..z)
        end
    end
end
-- No head/body-height visual obstruction on the center walking axis,
-- including the actual ferry vessel and original authored beach signage.
local blockers={}
for _,model in ipairs({haul,geometry}) do
    for _,part in ipairs(model:GetDescendants()) do
        if part:IsA("BasePart") and part.Transparency<1 then
            local cf,size=part.CFrame,part.Size
            local hx=(math.abs(cf.r[1])*size.X+math.abs(cf.r[2])*size.Y+math.abs(cf.r[3])*size.Z)/2
            local hy=(math.abs(cf.r[4])*size.X+math.abs(cf.r[5])*size.Y+math.abs(cf.r[6])*size.Z)/2
            local hz=(math.abs(cf.r[7])*size.X+math.abs(cf.r[8])*size.Y+math.abs(cf.r[9])*size.Z)/2
            if cf.Y+hy>7.6 and cf.Y-hy<13.2 then table.insert(blockers,{part=part,x=cf.X,z=cf.Z,hx=hx,hz=hz}) end
        end
    end
end
local x,z=0,0
for _,q in ipairs(L.FerryWaypoints) do
    local d=math.ceil(math.sqrt((q.x-x)^2+(q.z-z)^2)*4)
    for k=0,d do
        local a=k/d;local px,pz=x+(q.x-x)*a,z+(q.z-z)*a
        if px*px+pz*pz>18^2 then
            for _,v in ipairs(blockers) do
                check(math.abs(v.x-px)>v.hx+1.1 or math.abs(v.z-pz)>v.hz+1.1,
                    "ferry walk visual obstacle "..v.part.Name.." at "..px..","..pz)
            end
        end
    end
    x,z=q.x,q.z
end
-- Reproduce former radial guide defect (-43,80 -> 0,80 across water)
-- with authored collision: the repaired guide follows actual deck instead.
local T=require("./FirstTrail")
for _,goal in ipairs({{0,0},{0,-29},{106,-182}}) do
    local points=T.path(C,-43,80,goal[1],goal[2],M)
    for i=2,#points do
        local a,b=points[i-1],points[i]
        local n=math.max(1,math.ceil(math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)*4))
        for k=0,n do
            local u=k/n;local x,z=a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u
            local hit=methods.Raycast(workspace,Vector3.new(x,10,z),Vector3.new(0,-8,0),{FilterDescendantsInstances={haul}})
            check(hit and math.abs(hit.Position.Y-6)<.02 and M.onWalkable("starter",x,z),"actual FirstTrail ferry path unsupported")
        end
    end
end
for _,b in ipairs({A,B}) do path(b,{{-32,-162},{-32,-20},{-8,-20},{0,0}}) end
local oldA=snapshot(A)
calm(4)
for i,q in ipairs(L.FerryWaypoints) do
    if i==6 then calm(3) end
    walk(A,q.x,q.z)
    check(held(A)=="" and event(A,"Found")==0,"bypass acquired a duck at "..i)
end
check(event(A,"Wave")==0 and event(A,"Splash")==0,"dedicated actual dry route has no hazard failure")
unchanged(A,oldA)
trigger(A,prompt("main1_ferry"))
check(Transit.zone(A.p)=="outer","actual pickup-free player can board")
unchanged(A,oldA)
check(Transit.zone(B.p)=="starter","peer remains starter")
-- The original challenge still carries real ducks. A held flock cannot
-- board through the same gate and denial never cashes it in.
calm(3)
walk(B,0,29);check(held(B)~="","actual old Lilac pickup")
path(B,{{0,43},{0,73},{0,95},{-5,101}})
local carrying=held(B);check(carrying~="","actual old path reaches ferry carrying")
local oldB=snapshot(B)
trigger(B,prompt("main1_ferry"))
check(Transit.zone(B.p)=="starter" and held(B)==carrying,"bank-first denial retains real flock")
unchanged(B,oldB)
-- Free return remains real, not a remote warp or new allowance.
walk(A,-22,M.Zones.outer.z);trigger(A,prompt("outer_ferry_back"))
check(Transit.zone(A.p)=="starter" and held(A)=="","actual free ferry return")
unchanged(A,oldA)
print("PASS six actual supported dry rectangles, genuine pickup-free walk from bank, correct free ferry both ways, held-denial no receipt, isolated peer")
