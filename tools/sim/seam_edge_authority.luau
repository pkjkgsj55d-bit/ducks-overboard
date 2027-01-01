-- Strict seam-edge regression with exact generated geometry + current server authority.
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local A,B=once("A"),once("B")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local Transit=server.cache.MapExpansionSession
local Jump=server.cache.JumpProgressionService
local Evidence=server.cache.AcceptedMovementEvidence
local O=server.cache.OuterRescueRoute
wait(.8)
local g=workspace.MapExpansionPreview
local harbor=workspace.Harbor
local side=if SEED==2 or SEED==4 then -1 else 1
local jumpCase=SEED>=3
local function walk(b,x,z)
    for _=1,5000 do
        local at=b.r.Position
        local dx,dz=x-at.X,z-at.Z
        local d=math.sqrt(dx*dx+dz*dz)
        if d<.06 then b.r.AssemblyLinearVelocity=Vector3.zero;wait(.1);return end
        local go=math.min(d,17/30)
        b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
        b.r.AssemblyLinearVelocity=Vector3.new(dx/d*17,0,dz/d*17)
        step(1/30)
    end
    error("walk failed "..x..","..z)
end
local function path(b,a) for _,q in ipairs(a) do walk(b,q[1],q[2]) end end
local function bank(b) path(b,{{-32,-162},{-32,-20},{-8,-20},{0,0}}) end
local function calm(lane,seconds)
    for _=1,1800 do
        local w,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),lane)
        if not w and eta>=seconds then return end
        step(1/30)
    end
    error("no calm")
end
local function count(b,n)
    local c=0
    for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==n then c+=1 end end
    return c
end
local function stats(b)
    return {b.p:GetAttribute("Flock"),b.p:GetAttribute("Saved"),b.p:GetAttribute("Score"),petState[b.p.Name].creditedDucks,petState[b.p.Name].tokens,Transit.snapshot(b.p).generation}
end
local function floorAt(x,z,roots)
    local hit=methods.Raycast(workspace,Vector3.new(x,20,z),Vector3.new(0,-22,0),{FilterDescendantsInstances=roots})
    return if hit then hit.Position.Y else nil
end
-- Actual static map plus server-runtime models, not a synthetic water plane.
local all={harbor,g.StarterLink,g.outer}
for _,z in ipairs({119.5,120,123.9,124,124.5,125,125.5,127,130,149.9,150.1}) do
    print("PHYSICAL",z,"center",floorAt(0,z,all),"off edge",floorAt(side*9.2,z,all),
        "starter floor",floorAt(side*9.2,z,{harbor,g.StarterLink}),
        "outer floor",floorAt(side*9.2,z,{g.outer}),"starter envelope",M.starterEnvelope(side*9.2,z))
end
wait(.8);bank(A);bank(B)
-- One goes to Outer with empty flock via the actual free ferry.
calm(4,9)
for i,q in ipairs(M.RescueCells.FerryWaypoints) do if i==6 then calm(3,9) end;walk(A,q.x,q.z) end
check(A.p:GetAttribute("Flock")=="","empty ferry")
local gate=g.main1_ferry
local pr=gate:FindFirstChild("Server transit prompt anchor").VerifiedTransit
context={player=A.p};pr.Triggered:Fire(A.p);context=nil;wait(.8)
check(Transit.zone(A.p)=="outer","genuine outer")
-- Take a genuine outer pickup then approach the seam from the north island.
local third=O.Spots[3]
path(A,{{0,322},{12,250},{third.x,third.z}})
check(#A.p:GetAttribute("Flock")>0,"outer bird carried")
path(A,{{side*5.5,180},{side*5.5,150},{side*5.5,127}})
check(Transit.zone(A.p)=="outer" and #A.p:GetAttribute("Flock")>0,"outer seam carrier")
-- Starter carries a genuine Lilac bird. Calm interval sufficient to traverse.
calm(3,9)
walk(B,0,29)
check(#B.p:GetAttribute("Flock")>0,"starter real bird")
path(B,{{0,55},{side*5.5,82},{side*5.5,121}})
check(Transit.zone(B.p)=="starter" and #B.p:GetAttribute("Flock")>0,"starter seam carrier")
local function eq(a,b,label) check(a==b,label..": "..tostring(a).." != "..tostring(b)) end
local function noGrant(b,before)
    local after=stats(b)
    for i=1,6 do eq(after[i],before[i],"seam ledger/tenancy "..i) end
end
local function zoneFloor(zone,x,z)
    return floorAt(x,z,if zone=="starter" then {harbor,g.StarterLink} else {g.outer})
end
local function edge(b,way)
    local zone=Transit.zone(b.p)
    local before=stats(b)
    local splashes=count(b,"Splash")
    local health=b.h.Health
    local vy=0
    local landedWater=false
    local highest=6
    -- The original actual failure is at step9/16; continue to step24
    -- while the body remains in the deliberately narrow |X|<=16 band.
    for n=1,(if jumpCase then 26 else 24) do
        local old=b.r.Position
        local nx,nz=old.X+side*.36,old.Z+way*.46
        local fy=old.Y-3
        if jumpCase and n==5 then vy=b.h.JumpPower end
        local floor=floorAt(nx,nz,all)
        if floor and floor<5 and fy>=5.35 then
            for _,o in ipairs(M.FootOffsets) do
                local q=floorAt(nx+o.x,nz+o.z,all)
                if q and math.abs(q-6)<.001 then floor=q;break end
            end
        end
        if floor and fy<=floor+.001 and vy<=0 then fy=floor;vy=0 else
            vy-=196.2/30;fy+=vy/30
            if floor and fy<=floor and old.Y-3>=floor then fy=floor;vy=0 end
        end
        highest=math.max(highest,fy)
        b.r.CFrame=CFrame.new(nx,fy+3,nz)
        b.r.AssemblyLinearVelocity=Vector3.new(side*10.8,vy,way*13.8)
        step(1/30)
        local result=b.r.Position
        if math.abs(result.Y-(fy+3))>.02 or math.abs(result.X-nx)>.02 then
            error("seam altered physical Y/X or reset "..zone.." at step "..n.." actual "..result.X..","..result.Z)
        end
        check(math.abs(result.Z-nz)<=1.5,"only tiny adjacent Z refusal")
        check(math.abs(result.X)<=16 and Transit.zone(b.p)==zone,"source ownership")
        check(count(b,"Splash")==splashes,"legitimate edge movement scattered ducks")
        local e=Evidence.read(b.p)
        if e and e.supportKind=="water" then landedWater=true end
        noGrant(b,before)
    end
    b.r.AssemblyLinearVelocity=Vector3.zero;wait(.16)
    check(landedWater and math.abs(b.r.Position.Y-4.6)<.02,"real water landing")
    if jumpCase then check(highest>10,"real launched flight preserved") end
    local ev=Evidence.read(b.p)
    check(ev and ev.supportKind=="water" and zoneFloor(zone,b.r.Position.X,b.r.Position.Z)==1.6,"genuine source water support")
    check(b.h.Health<health and b.h.Health>0,"ordinary soak remains active")
    eq(count(b,"Splash"),splashes,"no false reset")
    noGrant(b,before)
    print("PASS DIAGONAL",zone,side,"held",before[1],"water",b.r.Position.X,b.r.Position.Z,"health",b.h.Health,"peak",highest)
    -- Turn away from the tenancy boundary and wade normally on actual
    -- source seabed. No corrected/forged deck or spawned reward.
    local function wade(x,z)
        for _=1,180 do
            local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
            if d<.06 then b.r.AssemblyLinearVelocity=Vector3.zero;wait(.1);return end
            local go=math.min(d,16/30)
            local nx,nz=at.X+dx/d*go,at.Z+dz/d*go
            local ground=zoneFloor(zone,nx,nz)
            check(ground and math.abs(ground-1.6)<.001,"real source wade floor")
            b.r.CFrame=CFrame.new(nx,ground+3,nz)
            b.r.AssemblyLinearVelocity=Vector3.new(dx/d*16,0,dz/d*16)
            step(1/30)
            check(count(b,"Splash")==splashes,"ordinary wade reset")
        end
        error("wade did not arrive")
    end
    local shoreZ=if zone=="starter" then 121 else 127
    wade(b.r.Position.X,shoreZ);wade(side*10.5,shoreZ)
    ev=Evidence.read(b.p)
    check(ev and ev.supportKind=="water","verified water launch")
    -- Actual standard ballistic launch from Y1.6 onto the true source deck.
    local power=b.h.JumpPower
    check(power==58,"water launch uses baseline")
    local start=b.r.Position.X
    local down=false
    for i=1,30 do
        local t=i/30
        local x=side*math.max(5.5,math.abs(start)-17*t)
        local feet=1.6+power*t-.5*196.2*t*t
        local v=power-196.2*t
        local ground=zoneFloor(zone,x,shoreZ)
        if v<0 and ground and feet<=ground then feet=ground;down=true end
        b.r.CFrame=CFrame.new(x,feet+3,shoreZ)
        b.r.AssemblyLinearVelocity=Vector3.new(if math.abs(x)>5.5 then -side*17 else 0,if down then 0 else v,0)
        step(1/30)
        check(count(b,"Splash")==splashes,"actual water jump reset")
        if down then break end
    end
    wait(.16)
    ev=Evidence.read(b.p)
    check(down and ev and ev.supportKind=="deck" and not Jump.snapshot(b.p).flightActive,"actual jump lands back on source deck")
    noGrant(b,before)
    print("PASS WADE RETURN",zone,side,b.r.Position.X,b.r.Position.Z)
end
edge(B,1)
edge(A,-1)
-- Normal real bank route after recovery. May pick up other genuine birds
-- along the way; actual physical bank/credit totals cannot be seam grants.
local function flock(b) local n=0;for _ in string.gmatch(b.p:GetAttribute("Flock") or "","[^,]+") do n+=1 end;return n end
local old=stats(B)
local bcount=flock(B)
calm(3,9)
path(B,{{side*5.5,106},{side*5.5,82},{side*5.5,61},{0,61},{0,49},{side*5.5,49},{side*5.5,0},{0,0}})
check(flock(B)==0 and B.p:GetAttribute("Saved")>=old[2]+bcount and petState[B.p.Name].creditedDucks>=old[4]+bcount,"starter ordinary bank after recovery")
old=stats(A);local acount=flock(A)
path(A,{{side*5.5,180},{-12,250},{12,300},{12,322},{0,420}})
check(flock(A)==0 and A.p:GetAttribute("Saved")>=old[2]+acount and petState[A.p.Name].creditedDucks>=old[4]+acount,"outer ordinary bank after recovery")
print("PASS BANK BOTH",B.p:GetAttribute("Saved"),A.p:GetAttribute("Saved"))
print("PASS actual narrow seam edges both zones, real carried ducks, physical water/soak, ordinary climb and bank")

-- Native-like sustained W at the left edge. Real water damage is not waived:
-- after the fifth soak a normal trip loss is legitimate, earlier boundary
-- resets are not. Separately prove the refusal spends raw movement credit.
local function starterCarrier(name,sign)
    local P=once(name);raw[P.h].p.MaxHealth=100
    wait(.8);bank(P);calm(3,9);walk(P,0,29)
    check(#P.p:GetAttribute("Flock")>0,"hostile/hold carrier has real ducks")
    path(P,{{0,55},{sign*5.5,82},{sign*5.5,121}})
    check(Transit.zone(P.p)=="starter","source side near edge")
    return P
end
local function physicalEdgeStep(P,dx,dz,vy)
    local at=P.r.Position
    local nx,nz=at.X+dx,at.Z+dz
    local fy=at.Y-3
    local ground=floorAt(nx,nz,all)
    if ground and ground<5 and fy>=5.35 then
        for _,o in ipairs(M.FootOffsets) do
            local q=floorAt(nx+o.x,nz+o.z,all)
            if q and math.abs(q-6)<.001 then ground=q;break end
        end
    end
    if ground and fy<=ground+.001 and vy<=0 then fy=ground;vy=0 else
        vy-=196.2/30;fy+=vy/30
        if ground and fy<=ground and at.Y-3>=ground then fy=ground;vy=0 end
    end
    P.r.CFrame=CFrame.new(nx,fy+3,nz)
    P.r.AssemblyLinearVelocity=Vector3.new(30*dx,vy,30*dz)
    step(1/30)
    return vy,nx,nz,fy
end
if SEED==2 then
    local P=starterCarrier("NativeHold",-1)
    local before=stats(P)
    local splash,soak=count(P,"Splash"),count(P,"Soak")
    local vy=0
    for _=1,10 do
        vy=physicalEdgeStep(P,-.36,.46,vy)
        eq(count(P,"Splash"),splash,"native-like pre-hold")
    end
    check(math.abs(P.r.Position.X+9.1)<.02,"native reported lateral range")
    local start=clock
    for i=1,150 do
        local health=P.h.Health
        local oldSoaks=count(P,"Soak")
        vy=physicalEdgeStep(P,0,if P.r.Position.Y-3<C.WaterLine then .4 else .46,vy)
        if count(P,"Splash")>splash then
            check(health<=20.01 and oldSoaks-soak>=4 and clock-start>=4.4,
                "native W reset before ordinary soak depletion")
            eq(count(P,"Splash"),splash+1,"single legitimate water loss")
            print("PASS NATIVE W",clock-start,"seconds then normal fifth-soak loss, not boundary reset")
            break
        end
        noGrant(P,before)
        if i==150 then print("PASS NATIVE W 5s, no premature boundary reset, remaining health",P.h.Health) end
    end
elseif SEED==1 then
    local P=starterCarrier("Budget",1)
    local splashes=count(P,"Splash")
    local vy=0
    for _=1,24 do
        vy=physicalEdgeStep(P,.36,.46,vy);eq(count(P,"Splash"),splashes,"real budget probe approach")
    end
    P.r.AssemblyLinearVelocity=Vector3.zero;wait(.16)
    local e=Evidence.read(P.p)
    check(e and e.supportKind=="water" and P.h.Health>=60,"real water probe before excess push")
    local x,y,z=P.r.Position.X,P.r.Position.Y,P.r.Position.Z
    -- A delayed observed position can already be moving back toward the
    -- source. Do not freeze that valid inward velocity during refusal.
    P.r.CFrame=CFrame.new(x,y,z+.6)
    P.r.AssemblyLinearVelocity=Vector3.new(0,0,-12)
    step(.05)
    check(math.abs(P.r.Position.Z-z)<.03 and P.r.AssemblyLinearVelocity.Z==-12,"inward velocity preserved")
    -- A fixed .05s accepted interval regains 1.3 studs of normal budget.
    -- Request 2.4 raw studs (within per-step adjacent cap 2.5), but only
    -- Z gets refused. If corrected motion refunded raw credit indefinitely
    -- there would be no budget exhaustion; correct implementation rejects.
    local denied=nil
    for i=1,15 do
        P.r.CFrame=CFrame.new(x,y,z+2.4)
        P.r.AssemblyLinearVelocity=Vector3.new(0,0,48)
        step(.05)
        if count(P,"Splash")>splashes then denied=i;break end
        check(math.abs(P.r.Position.Z-z)<.03,"raw budget probe corrects only Z")
    end
    check(denied and denied>=4 and denied<=15,"raw refused motion never drains budget")
    print("PASS RAW SPENT CREDIT",denied,"bounded attempts then denied, no refund")
    -- The ordinary acceptance path still rejects a distant proposed motion
    -- disguised as a near seam and a forged public MapZone attribute.
    wait(.8);calm(3,9)
    path(P,{{0,55},{5.5,82},{5.5,121}})
    local gen=Transit.snapshot(P.p).generation
    local before=stats(P)
    splashes=count(P,"Splash")
    P.p:SetAttribute("MapZone","outer")
    P.r.CFrame=CFrame.new(16,22,129);P.r.AssemblyLinearVelocity=Vector3.new(30,58,30)
    step(.05);wait(.16)
    check(count(P,"Splash")>splashes and Transit.zone(P.p)=="starter" and Transit.snapshot(P.p).generation==gen,
        "oversized/forged seam request not normalized into acceptance")
    local after=stats(P)
    for i=2,5 do eq(after[i],before[i],"forged request no synthetic reward") end
    print("PASS OVERSIZED FORGED denied")
    -- Lose the actual old source seabed while foreign water still exists.
    -- The hypothetical support probe must not borrow that foreign floor.
    wait(.8);calm(3,9)
    path(P,{{0,55},{5.5,82},{5.5,121}})
    splashes=count(P,"Splash")
    vy=0
    for _=1,24 do vy=physicalEdgeStep(P,.36,.46,vy) end
    P.r.AssemblyLinearVelocity=Vector3.zero;wait(.16)
    e=Evidence.read(P.p)
    check(e and e.supportKind=="water","actual source support before removal")
    x,y,z=P.r.Position.X,P.r.Position.Y,P.r.Position.Z
    local seabed
    for _,part in ipairs(harbor.Shallows:GetChildren()) do
        if part:IsA("BasePart") and part.CanCollide then seabed=part;break end
    end
    check(seabed~=nil,"actual source seabed")
    local oldParent=seabed.Parent;seabed.Parent=nil
    check(zoneFloor("starter",x,z)==nil and floorAt(x,z,{g.outer})==1.6,"only foreign water remains")
    P.r.CFrame=CFrame.new(x,y,z+2.2);P.r.AssemblyLinearVelocity=Vector3.new(0,0,44)
    step(.05);wait(.16)
    check(count(P,"Splash")>splashes,"unsupported source correction not fail closed")
    seabed.Parent=oldParent
    print("PASS MISSING SOURCE SUPPORT denied without borrowing foreign water")
end

