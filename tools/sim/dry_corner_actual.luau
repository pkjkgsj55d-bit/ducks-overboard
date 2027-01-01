-- Genuine four-duck acquisition and same-height diagonal movement through both coast corners.
-- Actual generated geometry and Dock authority via main_spawn_hub_setup; not a native physics simulation.
local A,B=once("East"),once("West")
raw[A.h].p.MaxHealth=100 raw[B.h].p.MaxHealth=100
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(1)
local Evidence=server.cache.AcceptedMovementEvidence
local Transit=server.cache.MapExpansionSession
local L=M.RescueCells
local function flock(b) local n=0 for _ in (b.p:GetAttribute("Flock") or ""):gmatch("[^,]+") do n+=1 end return n end
local function tokens(b) return petState[b.p.Name].tokens end
local function event(b,name) local n=0 for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==name then n+=1 end end return n end
local function dry(x,z)
    local hit=methods.Raycast(workspace,Vector3.new(x,10,z),Vector3.new(0,-5,0),{FilterDescendantsInstances={haul}})
    return hit~=nil and math.abs(hit.Position.Y-6)<.01
end
-- Exact geometric parity on both new rectangles and their adjacent bounds.
local mismatch=0
for _,r in ipairs({{32,50},{-50,-42}}) do
    for x=r[1]-1,r[2]+1,.5 do
        for z=-148,-130,.5 do
            if M.onWalkable("starter",x,z)~=dry(x,z) then mismatch+=1 end
        end
    end
end
check(mismatch==0,"server predicate vs exact collision corner grid")
local function walk(b,x,z)
    for _=1,1800 do
        local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=(dx*dx+dz*dz)^.5
        if d<.05 then wait(.1);return true end
        local go=math.min(d,17/30)
        b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*17,0,dz/d*17)
        step(1/30)
    end
    error("walk failed "..x..","..z)
end
local function run(b,side)
    local cell=L.StarterCells[if side==1 then 5 else 3]
    local best,dist=nil,1e9
    for _,s in ipairs(L.starterSpots(cell)) do
        local d=(s.x-side*55)^2+(s.z+135)^2
        if d<dist then best,dist=s,d end
    end
    check(best~=nil,"actual closest site")
    walk(b,0,-164);walk(b,side*100,-164);walk(b,side*100,-135);walk(b,best.x,best.z)
    check(flock(b)>0,"genuine acquired ducks")
    walk(b,side*54,-140)
    local held=flock(b)
    check(held==4,"exact four genuine acquired ducks")
    local cash=tokens(b)
    local saved=b.p:GetAttribute("Saved")
    local found,loss=event(b,"Found"),event(b,"Splash")
    local gap=0
    local before=b.r.Position
    local goal=Vector3.new(side*34,9,-150)
    for i=1,math.ceil((goal-before).Magnitude/(17/30)) do
        local d=goal-before;local pos=before+d*math.min(1,i*(17/30)/d.Magnitude)
        if not dry(pos.X,pos.Z) then gap+=1 end
        b.r.CFrame=CFrame.new(pos)
        b.r.AssemblyLinearVelocity=d.Unit*17
        step(1/30)
        if b.r.Position.X*b.r.Position.X+b.r.Position.Z*b.r.Position.Z<10^2 then break end
    end
    wait(.2)
    local after=flock(b)
    local e=Evidence.read(b.p)
    print("CORNER",side,"held",held,"after",after,"gap ticks",gap,"splash",event(b,"Splash")-loss,"end",b.r.Position.X,b.r.Position.Z,e and e.supportKind)
    check(tokens(b)==cash and b.p:GetAttribute("Saved")==saved,"no cash or physical grant during corner")
    check(event(b,"Found")==found,"no accidental corner pickup")
    check(Transit.zone(b.p)=="starter","no zone/portal effect")
    check(gap==0 and after==held and event(b,"Splash")==loss,"corner route must keep flock on actual dry support")
    check(e and e.supported and e.supportKind=="deck" and math.abs(b.r.Position.X-goal.X)<.05,"continuous final deck")
end
run(A,1);run(B,-1)
print("PASS exact generated corner support parity and actual acquired-flock route")