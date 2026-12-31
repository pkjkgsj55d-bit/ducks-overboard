-- Actual authority regression for server-observed hitches; not native network/physics.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby","FirstTrail"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
-- Actual generated outer geometry, accurate analytic cylinder/bridge support.
-- Starter fixture is the authored support envelope, not a native physics engine.
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
local base=Instance.new("Part");base.Name="Mock Harbor deck";base.Size=Vector3.new(1,1,1);base.Anchored=true;base.CanQuery=true;base.CanCollide=true;base.Parent=harbor
RaycastParams={new=function() return {} end}
function methods.Raycast(_,from,ray,params)
    local root=params.FilterDescendantsInstances[1]
    if root==harbor then
        if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
            return {Instance=base,Position=Vector3.new(from.X,6,from.Z)}
        end
        return nil
    end
    local best=nil
    for _,p in ipairs(root:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
            local x,z=from.X-p.Position.X,from.Z-p.Position.Z
            local top,inside
            if p.Name=="Walkable island" then
                top=p.Position.Y+p.Size.X/2;inside=x*x+z*z<=(p.Size.Y/2)^2
            else
                top=p.Position.Y+p.Size.Y/2;inside=math.abs(x)<=p.Size.X/2 and math.abs(z)<=p.Size.Z/2
            end
            if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
            end
        end
    end
    return best
end
local server,parent={},{}
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService","AcceptedMovementEvidence"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"MAIN1 SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
local function new(n)
    local p,r,h=addPlayer(n,844,390,2);Players.PlayerAdded:Fire(p)
    return {p=p,r=r,h=h}
end

local A,B,Cc,D=new("A"),new("B"),new("C"),new("D")
local function health(b) raw[b.h].p.MaxHealth=100 end
for _,b in ipairs({A,B,Cc,D}) do health(b) end
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function walk(bs,x,z)
    for _=1,1500 do
        local done=true
        for _,b in ipairs(bs) do
            local p=b.r.Position
            local dx,dz=x-p.X,z-p.Z
            local d=math.sqrt(dx*dx+dz*dz)
            local nx=if d>18/30 then p.X+dx/d*18/30 else x
            local nz=if d>18/30 then p.Z+dz/d*18/30 else z
            b.r.CFrame=CFrame.new(nx,9,nz)
            b.r.AssemblyLinearVelocity=Vector3.new((nx-p.X)*30,0,(nz-p.Z)*30)
            if d>.05 then done=false end
        end
        step(1/30)
        if done then return end
    end
    error("walk never finished")
end
local function held(b) local n=0 for _ in string.gmatch(b.p:GetAttribute("Flock") or "","[^,]+") do n+=1 end return n end
local function taken(b,i) return (b.p:GetAttribute("Taken") or ""):sub(i,i) end
local function saved(b) return b.p:GetAttribute("Saved") end
local function rate(b,n) check(b.p:GetAttribute("DuckRefillSeconds")==n,"expected rate "..n) end
local function leave(b) Players.PlayerRemoving:Fire(b.p);b.p.Parent=nil end
wait(.6)
-- Exact generated Outer builder support and visual clearance at newly
-- appended island-side pickup footprints (no synthetic movement grants).
local outer=server.cache.OuterRescueRoute
local geometry=workspace.MapExpansionPreview.outer
for i,spot in ipairs(outer.Spots) do
    if i>15 then
        for a=0,7 do
            local angle=a*math.pi/4
            local hit=methods.Raycast(workspace,Vector3.new(spot.x+1.25*math.cos(angle),10,spot.z+1.25*math.sin(angle)),
                Vector3.new(0,-8,0),{FilterDescendantsInstances={geometry}})
            check(hit and math.abs(hit.Position.Y-6)<.02,"actual Outer extra dry footprint "..i)
        end
        for _,part in ipairs(geometry:GetDescendants()) do
            if part:IsA("BasePart") and part.Transparency<1 then
                local c,size=part.CFrame,part.Size
                local hx=(math.abs(c.r[1])*size.X+math.abs(c.r[2])*size.Y+math.abs(c.r[3])*size.Z)/2
                local hy=(math.abs(c.r[4])*size.X+math.abs(c.r[5])*size.Y+math.abs(c.r[6])*size.Z)/2
                local hz=(math.abs(c.r[7])*size.X+math.abs(c.r[8])*size.Y+math.abs(c.r[9])*size.Z)/2
                check(c.Y+hy<=6.2 or c.Y-hy>=8.8 or math.abs(c.X-spot.x)>=hx+1.25 or math.abs(c.Z-spot.z)>=hz+1.25,
                    "actual Outer extra visual clear "..i.." "..part.Name)
            end
        end
    end
end
for _,b in ipairs({A,B,Cc,D}) do
    rate(b,3.5)
    check(#b.p:GetAttribute("Taken")==423 and #b.p:GetAttribute("OuterTaken")==279 and #b.p:GetAttribute("StormTaken")==9,"actual visible supply bits")
    check(petState[b.p.Name].tokens==40 and petState[b.p.Name].creditedDucks==0,"clean earned state")
end
walk({A,B,Cc,D},0,-29)
for _,b in ipairs({A,B,Cc,D}) do check(held(b)==1 and taken(b,1)=="2" and saved(b)==0,"four independent same-site captures") end
walk({A,B,Cc,D},0,-17)
local bank=clock
for _,b in ipairs({A,B,Cc,D}) do
    check(saved(b)==1 and held(b)==0 and taken(b,1)=="1","four genuine banks")
    check(petState[b.p.Name].tokens==48 and petState[b.p.Name].creditedDucks==1,"exact physical currency and tokens")
end
leave(Cc);leave(D);wait(.1);rate(A,5);rate(B,5)
-- Departure changes the NEXT receipt only, not any current cooldown.
leave(B);wait(.1);rate(A,7)
while clock-bank<3.2 do step(1/30) end
check(taken(A,1)=="1","departure did not prematurely refill")
while clock-bank<3.6 do step(1/30) end
check(taken(A,1)=="0","four-player receipt preserved short deadline after departure")
check(saved(A)==1 and petState[A.p.Name].creditedDucks==1,"refill never grants currency")
-- Rejoin with a second independent player and capture an appended spot via
-- a valid edge path, not the old centerline and not a synthetic grant.
local E=new("E");health(E);wait(.3);rate(A,5);rate(E,5)
-- Wait through the first two waves; east lane's next crest starts at t=41.
while clock<35.8 do step(1/30) end
walk({A,E},0,0);walk({A,E},22,-7);walk({A,E},46.3,-7);walk({A,E},46.3,-14)
local C=server.cache.Config or assert(loadstring(SRC.Config))()
local extra
for i,s in ipairs(C.Spots) do if i>C.CoreSpotCount and s.x==46.3 and s.z==-14 then extra=i end end
check(extra~=nil,"actual appended site")
for _,b in ipairs({A,E}) do check(taken(b,extra)=="2" and held(b)==1,"appended site captured once by each player") end
walk({A,E},46.3,-7);walk({A,E},22,-7);walk({A,E},0,0)
local bank2=clock
check(saved(A)==2 and petState[A.p.Name].creditedDucks==2 and petState[A.p.Name].tokens==56,"A second exact earned bank")
check(saved(E)==1 and petState[E.p.Name].creditedDucks==1 and petState[E.p.Name].tokens==48,"E independent fresh bank")
-- Timestamp is within one second of arrival at center (bank occurs at rim).
while clock-bank2<3.8 do step(1/30) end
check(taken(A,extra)=="1" and taken(E,extra)=="1","two-player receipt remained unavailable before its deadline")
while clock-bank2<5.2 do step(1/30) end
check(taken(A,extra)=="0" and taken(E,extra)=="0","two-player five-second receipt replenished")
-- Dead characters do not count; a new live character resets rate without
-- changing earned physical state or giving another rescue.
raw[E.h].p.Health=0;wait(.15);rate(A,7)
raw[E.h].p.Health=100;wait(.15);rate(A,5)
leave(E);wait(.1);rate(A,7)
check(saved(A)==2 and petState[A.p.Name].creditedDucks==2 and petState[A.p.Name].tokens==56,"death/recovery/leave do not grant ducks")
while clock<52 do step(1/30) end
walk({A},22,-7);walk({A},46.3,-7);walk({A},46.3,-14)
check(held(A)==1 and taken(A,extra)=="2","solo appended capture")
walk({A},46.3,-7);walk({A},22,-7);walk({A},0,0)
local bank3=clock
check(saved(A)==3 and petState[A.p.Name].creditedDucks==3 and petState[A.p.Name].tokens==64,"solo earned exact bank")
while clock-bank3<5.6 do step(1/30) end
check(taken(A,extra)=="1","solo receipt remains unavailable until seven seconds")
while clock-bank3<7.2 do step(1/30) end
check(taken(A,extra)=="0" and saved(A)==3,"solo seven second refill without grant")
print("PASS actual four-to-two-to-solo, appended dry site, independent capture, exact physical/credit/token bank and immutable refill deadlines; 264 actual Outer extras supported/clear")

-- Four real private captures and receipts inside a new rescue cell.
local F,G,H=new("F"),new("G"),new("H")
for _,b in ipairs({F,G,H}) do health(b) end
wait(.3)
local group={A,F,G,H}
for _,b in ipairs(group) do rate(b,3.5) end
local before={}
for _,b in ipairs(group) do
    before[b]={saved=saved(b),credit=petState[b.p.Name].creditedDucks,tokens=petState[b.p.Name].tokens}
end
-- Dry, pickup-free bypass along the old east pier, then the new safe
-- horizontal connector and local bank axis. No forced transition/warp.
local calm=false
for _=1,1800 do
    local front,eta=C.wave(clock,2)
    if not front and eta>=9 then calm=true;break end
    step(1/30)
end
check(calm,"actual east pier calm route available")
for _,q in ipairs({{19,-5.7},{47,-5.7},{49,0},{61,0},{64,-5.7},
    {102,-5.7},{126,0},{180,0},{180,58}}) do
    walk(group,q[1],q[2])
    for _,b in ipairs(group) do
        check(held(b)==0 and saved(b)==before[b].saved,
            "new cell arrival bypass has no pickup/receipt at "..q[1]..","..q[2])
    end
end
local id
for i,s in ipairs(C.Spots) do if s.x==166 and s.z==33.5 then id=i end end
check(id and id>C.LegacySpotCount,"exact new site exists")
walk(group,180,33.5);walk(group,166,33.5)
for _,b in ipairs(group) do
    check(held(b)==1 and taken(b,id)=="2" and saved(b)==before[b].saved,"four independently carry new local cell site")
end
walk(group,180,33.5);walk(group,180,58)
local at=clock
for _,b in ipairs(group) do
    check(held(b)==0 and taken(b,id)=="1" and saved(b)==before[b].saved+1,"real new local bank receipt")
    check(petState[b.p.Name].creditedDucks==before[b].credit+1 and petState[b.p.Name].tokens==before[b].tokens+8,
        "new local bank exact one physical/credit/token payout")
end
leave(F);leave(G);wait(.1);rate(A,5);rate(H,5)
while clock-at<2.3 do step(1/30) end
check(taken(A,id)=="1" and taken(H,id)=="1","new local bank cooldown not retimed after departure")
while clock-at<3.7 do step(1/30) end
check(taken(A,id)=="0" and taken(H,id)=="0","new local bank exact four-player refill restored")
walk({A,H},180,33.5);walk({A,H},166,33.5)
check(held(A)==1 and held(H)==1,"two players independently collect replenished new cell site")
walk({A,H},180,33.5);walk({A,H},180,58)
check(saved(A)==before[A].saved+2 and saved(H)==before[H].saved+2,"two actual repeated local bank receipts")
print("PASS four then two actual players walk connected expansion, safe no-pickup corridor, private new site, one physical/local receipt, cooldown preserved")
