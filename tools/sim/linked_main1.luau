-- Actual Dock + PetService + transit prompt + generated geometry in the strict Roblox mock.
assert(SRC.Dock and SRC.MapTransit and SRC.MapExpansion and SRC.JumpProgressionService)
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby"}) do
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
    local best=nil
    for _,root in ipairs(params.FilterDescendantsInstances) do
        if root==harbor then
            local along,side=math.max(math.abs(from.X),math.abs(from.Z)),math.min(math.abs(from.X),math.abs(from.Z))
            local old=from.X^2+from.Z^2<=24^2 or (along>=21 and along<=92 and side<=9)
                or (along>=45 and along<=65 and side<=18) or (along-94)^2+side^2<=17^2
            if old and from.Y>=6 and from.Y+ray.Y<=6 then
                best={Instance=base,Position=Vector3.new(from.X,6,from.Z)}
            end
        else
            for _,p in ipairs(root:GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
                    local x,z=from.X-p.Position.X,from.Z-p.Position.Z
                    local top,inside
                    if p.Name=="Walkable island" or p.Name=="Walkable arrival plaza" then
                        top=p.Position.Y+p.Size.X/2;inside=x*x+z*z<=(p.Size.Y/2)^2
                    else
                        top=p.Position.Y+p.Size.Y/2;inside=math.abs(x)<=p.Size.X/2 and math.abs(z)<=p.Size.Z/2
                    end
                    if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                        best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
                    end
                end
            end
        end
    end
    return best
end
local server,parent={},{}
for _,n in ipairs({"Profiles","PetService","EggMapArt","SecretObbySession","MapExpansionSession","JumpProgressionService"}) do parent[n]={__mod=n,Parent=parent} end
parent.WaitForChild=function(_,n) return parent[n] end
local function serve(n)
    local f=assert(loadstring(SRC[n],n));setfenv(f,envFor(server,n,{Parent=parent,Destroying=signal()}));resume(coroutine.create(f),server)
end
local function check(ok,why) assert(ok,"LINKED MAIN1 SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse")
local function new(n)
    local p,r,h=addPlayer(n,844,390,2);Players.PlayerAdded:Fire(p)
    return {p=p,r=r,h=h}
end
local A,B=new("A"),new("B")
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,90 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
local Transit=server.cache.MapExpansionSession
local Jump=server.cache.JumpProgressionService
local Pet=server.cache.PetService
local O=server.cache.OuterRescueRoute
check(Transit.ready() and Jump.ready(),"actual Dock bindings")
local geometry=workspace.MapExpansionPreview
check(geometry:GetAttribute("HazardsWired")==true,"actual live wave flag")
local function prompt(id)
    local m=geometry:FindFirstChild(id)
    for _,d in ipairs(m:GetDescendants()) do if d:IsA("ProximityPrompt") then return d end end
end
local ferry=prompt("main1_ferry")
local back=prompt("outer_ferry_back")
local main2=prompt("main2_gate")
check(ferry.Enabled and back.Enabled,"both ferry prompts")
local function trigger(b,pr)
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.18)
end
local function walk(b,x,z,feet)
    feet=feet or 6
    for _=1,1500 do
        local p=b.r.Position
        local dx,dz=x-p.X,z-p.Z
        local d=math.sqrt(dx*dx+dz*dz)
        -- Move <=18 studs/sec on the analytic deck.
        local nx=if d>18/30 then p.X+dx/d*18/30 else x
        local nz=if d>18/30 then p.Z+dz/d*18/30 else z
        b.r.CFrame=CFrame.new(nx,feet+3,nz)
        b.r.AssemblyLinearVelocity=Vector3.new((nx-p.X)*30,0,(nz-p.Z)*30)
        step(1/30)
        if math.abs(b.r.Position.X-x)<.05 and math.abs(b.r.Position.Z-z)<.05 then wait(.1);return end
    end
    error("walk never finished: "..x..","..z.." current "..b.r.Position.X..","..b.r.Position.Z)
end
local function eventCount(b,n)
    local count=0
    for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==n then count+=1 end end
    return count
end
local function giantAfter(delay)
    local t=workspace:GetServerTimeNow()+delay
    local cycle=math.ceil((t-18)/64)
    while cycle%3~=1 do cycle+=1 end
    return 18+64*cycle
end
local function untilTime(t)
    local delta=t-workspace:GetServerTimeNow()
    if delta>0 then wait(delta) end
end
local function credits(b)return petState[b.p.Name].creditedDucks end
local function tokens(b)return petState[b.p.Name].tokens end
local function saved(b)return b.p:GetAttribute("Saved") end
local function score(b)return b.p:GetAttribute("Score") end

-- Exact actual authored connector supports from starter spawn to outer hub.
-- Source fixture uses original starter analytic deck only; new halves, plaza,
-- island and bridges must raycast actual generated BaseParts.
local function groundedAt(id,x,z)
    local params={FilterDescendantsInstances=if id=="starter" then {harbor,geometry.StarterLink} else {geometry.outer}}
    local result=methods.Raycast(workspace,Vector3.new(x,9,z),Vector3.new(0,-4,0),params)
    return result and math.abs(result.Position.Y-6)<.001
end
for z=0,M.Zones.outer.z,.25 do
    local id=if z<M.Link.seamZ then "starter" else "outer"
    check(groundedAt(id,0,z),"real geometry gap at "..z)
end
check(not groundedAt("starter",15,120),"no invisible extra starter support")
check(not groundedAt("outer",30,145),"no invisible extra outer support")
check(geometry.StarterLink:FindFirstChild("Walkable promenade").CanCollide,"starter connector actual part")
check(geometry.outer.LinkedHarborPromenade:FindFirstChild("Walkable promenade").CanCollide,"outer connector actual part")
local function flock(b) local n=0;for _ in string.gmatch(b.p:GetAttribute("Flock") or "","[^,]+") do n+=1 end;return n end
local function advance(b,x,z)
    local p=b.r.Position
    local dx,dz=x-p.X,z-p.Z
    local d=math.sqrt(dx*dx+dz*dz)
    local nx=if d>18/30 then p.X+dx/d*18/30 else x
    local nz=if d>18/30 then p.Z+dz/d*18/30 else z
    b.r.CFrame=CFrame.new(nx,9,nz)
    b.r.AssemblyLinearVelocity=Vector3.new((nx-p.X)*30,0,(nz-p.Z)*30)
end
-- Both players genuinely walk simultaneously during initial safe starter
-- window. A avoids pickups, B intentionally carries existing starter birds.
walk(A,-5.7,0)
local Astart=Transit.snapshot(A.p).generation
local initSaved,initScore,initCredits,initTokens=saved(A),score(A),credits(A),tokens(A)
for _,target in ipairs({{-5.7,49},{0,49},{0,61},{-5.7,61},{-5.7,128}}) do
    local steps=0
    repeat
        advance(A,target[1],target[2]);advance(B,0,128);step(1/30)
        steps+=1
        assert(steps<400,"starter route did not reach waypoint")
    until math.abs(A.r.Position.X-target[1])<.01 and math.abs(A.r.Position.Z-target[2])<.01
end
for _=1,15 do advance(B,0,128);step(1/30) end
wait(.15)
print("cross result",Transit.zone(A.p),A.r.Position.X,A.r.Position.Z,flock(A),A.p:GetAttribute("MapTransitMessage"),Transit.zone(B.p),B.r.Position.Z,flock(B),B.p:GetAttribute("MapTransitMessage"))
check(Transit.zone(A.p)=="outer" and math.abs(A.r.Position.Z-128)<.1,"ordinary no-prompt crossing did not teleport")
check(Transit.snapshot(A.p).generation==Astart+1,"exact one crossing generation")
check(Transit.zone(B.p)=="starter" and B.r.Position.Z<124 and B.r.Position.Z>121,"carried starter flock blocked at seam only")
check(A.p:GetAttribute("DuckRefillSeconds")==7 and B.p:GetAttribute("DuckRefillSeconds")==7,
    "each live player in a separate verified zone receives solo refill")
check(flock(B)>0 and saved(B)==0 and credits(B)==0 and eventCount(B,"Splash")==0,"blocked walk preserves held flock with no payout")
check(B.p:GetAttribute("MapTransitMessage")=="Bank your flock before crossing the boardwalk.","truthful bank-first notice")
check(saved(A)==initSaved and score(A)==initScore and credits(A)==initCredits and tokens(A)==initTokens,"crossing no synthetic rewards")
print("PASS actual simultaneous physical crossing; source-side carried flock retained; A z="..A.r.Position.Z.." B z="..B.r.Position.Z)
-- Reach actual north island and exchange; first earned route bank, no ferry.
walk(A,-5.7,220);walk(A,-5.7,300)
local first=O.Spots[1]
walk(A,first.x,first.z)
check(flock(A)>0,"actual outer pickup after boardwalk")
local n=flock(A)
walk(A,0,322);walk(A,0,420)
check(saved(A)==initSaved+n and credits(A)==initCredits+n and tokens(A)==initTokens+8*n and flock(A)==0,"actual north bank exact")
print("PASS walk from starter into expanded route, bank actual "..n.." physical / "..credits(A).." credits / "..tokens(A).." tokens")
-- Return with actual outer bird: source side blocked, no scatter/mint.
walk(A,12,322);walk(A,12,250)
local third=O.Spots[3]
walk(A,third.x,third.z)
check(flock(A)>0,"real outer bird carried to seam")
local carried=flock(A)
walk(A,5.5,150);walk(A,5.5,126)
for _=1,15 do advance(A,5.5,121);step(1/30) end
wait(.15)
check(Transit.zone(A.p)=="outer" and A.r.Position.Z>=124 and A.r.Position.Z<127,"carried outer flock blocked on return side")
check(flock(A)==carried and saved(A)==n and credits(A)==n and eventCount(A,"Splash")==0,"return attempt keeps outer flock")
print("PASS reverse bank-first keeps "..carried.." outer ducks")
-- Bank and walk back without accidentally collecting new spot, preserving
-- route topology and movement credit through both generations.
walk(A,5.5,180);walk(A,-12,250);walk(A,12,300);walk(A,12,322);walk(A,0,420)
check(flock(A)==0 and saved(A)>=n+carried,"ordinary second bank")
walk(A,12,322);walk(A,12,250);walk(A,-12,245);walk(A,-5.5,180);walk(A,-5.5,128)
local before=Transit.snapshot(A.p).generation
local bank,bankXP,bankCredits,bankTokens=saved(A),score(A),credits(A),tokens(A)
walk(A,-5.5,121)
check(Transit.zone(A.p)=="starter" and math.abs(A.r.Position.Z-121)<.1,"walked physically back north")
check(Transit.snapshot(A.p).generation==before+1 and saved(A)==bank and score(A)==bankXP and credits(A)==bankCredits and tokens(A)==bankTokens,"return seam no award/extra generation")
-- A normal jump at this seam remains a real flight in its original zone;
-- preserve vertical input and clamp only cross-zone Z until supported.
local oldGen=Transit.snapshot(A.p).generation
local power=A.h.JumpPower
local airBefore=eventCount(A,"Splash")
local frames=math.ceil(2*power/196.2*30)
for i=1,frames do
    local age=i/30
    local h=math.max(0,power*age-98.1*age*age)
    local at=A.r.Position
    A.r.CFrame=CFrame.new(at.X,9+h,at.Z+.58)
    A.r.AssemblyLinearVelocity=Vector3.new(0,power-196.2*age,17.4)
    step(1/30)
    if h>1 then check(Transit.zone(A.p)=="starter","airborne cannot change zone") end
end
wait(.15)
check(eventCount(A,"Splash")==airBefore and Transit.zone(A.p)=="starter","ordinary seam jump never resets")
check(math.abs(A.r.Position.Z-M.Link.seamZ)<1 and not Jump.snapshot(A.p).flightActive,"real flight landed at original seam")
walk(A,-5.5,128)
check(Transit.zone(A.p)=="outer" and Transit.snapshot(A.p).generation==oldGen+1,"grounded crossing after real flight")
check(saved(A)==bank and credits(A)==bankCredits and tokens(A)==bankTokens,"seam flight no currency")
print("PASS genuine jump held on source side, landing then normal crossing")
-- Rapid unearned jump directly to Outer location with forged MapZone must
-- remain denied by the old starter envelope; no source proof or grant.
local Cc=new("C");wait(.25)
Cc.p:SetAttribute("MapZone","outer")
Cc.r.CFrame=CFrame.new(0,9,420);wait(.2)
check(Transit.zone(Cc.p)=="starter" and Cc.r.Position.Z<40 and saved(Cc)==0 and credits(Cc)==0,"remote warp/forged zone rejected")
print("PASS reverse physical crossing, no grant, hostile direct warp and forged zone rejected")
check(Transit.zone(B.p)=="starter" and flock(B)>0,"B not affected by A travel/banks")
print("PASS all actual linked Main1 routes isolated; no teleport, cross-zone carry, or reward exploit")

-- Standalone linked fixture can continue on the north island without changing
-- the exact endpoint used by the combined visual integration fixture.
if not HARBOR then
    local index
    for i,spot in ipairs(O.Spots) do if i>15 and spot.x==25 and spot.z==220 then index=i end end
    check(index~=nil,"new Outer dry site")
    walk(A,5.5,180);walk(A,25,220)
    check(flock(A)==1 and A.p:GetAttribute("OuterTaken"):sub(index,index)=="2","actual appended Outer site captured")
    walk(A,12,250);walk(A,12,322);walk(A,0,420)
    check(flock(A)==0 and saved(A)==bank+1 and credits(A)==bankCredits+1 and tokens(A)==bankTokens+8,
        "real new Outer physical bank exact, no synthetic multiplier")
    print("PASS actual appended Outer dry site capture/bank +1 physical/+1 credit/+8 tokens")
end
