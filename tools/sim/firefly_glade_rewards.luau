-- Current actual generated Harbor/Dock/MapTransit, real Firefly activity.
-- This uses accepted movement and real free ferries, never seeded progress.
VERBOSE=false
if not shared:FindFirstChild("FireflyGlade") then local h=make("Folder");h.Name="FireflyGlade";h.Parent=shared;data[h].mod="FireflyGlade" end
parent.DeckWatch={__mod="DeckWatch",Parent=parent}
parent.Rewards={__mod="Rewards",Parent=parent}
serve("FireflyGladeServer")
local F=require("./FireflyGlade")
local board=assert(Rep:FindFirstChild("FireflyGlade"))
local Transit=server.cache.MapExpansionSession
local E=server.cache.AcceptedMovementEvidence
local geometry=workspace.MapExpansionPreview
local bots={}
math.randomseed(SEED)
local function new(n)
    local b=once(n);raw[b.p].p.DisplayName="Captain "..n;raw[b.h].p.MaxHealth=100
    table.insert(bots,b);return b
end
local A,B=new("A"),new("B")
local function tick()
    for _,b in ipairs(bots) do
        local q=b.path and b.path[1]
        if q then
            local at=b.r.Position;local dx,dz=q[1]-at.X,q[2]-at.Z;local d=math.sqrt(dx*dx+dz*dz)
            if d<.08 then table.remove(b.path,1);b.r.AssemblyLinearVelocity=Vector3.zero
            else
                local go=math.min(d,17/30)
                b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
                b.r.AssemblyLinearVelocity=Vector3.new(dx/d*17,0,dz/d*17)
            end
        else b.r.AssemblyLinearVelocity=Vector3.zero end
    end
    step(1/30)
end
local function wait(s) for _=1,math.ceil(s*30) do tick() end end
wait(.6)
local function to(b,x,z)
    b.path={{x,z}}
    for _=1,6000 do
        if #b.path==0 then wait(.09);local e=E.read(b.p);check(e and e.supported and e.supportKind=="deck","actual accepted endpoint "..x..","..z);return end
        tick()
    end
    error("actual route never arrived "..x..","..z)
end
local function path(b,qs) for _,q in ipairs(qs) do to(b,q[1],q[2]) end end
local function calm(lane)
    for _=1,1800 do
        local t=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
        local front,eta=C.wave(t,lane)
        if not front and eta>=9 then return end
        tick()
    end
    error("no calm interval")
end
local function prompt(id)
    for _,q in ipairs(geometry[id]:GetDescendants()) do if q:IsA("ProximityPrompt") then return q end end
end
local function trigger(b,pr)
    context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.8)
end
local function travel(b)
    if Transit.zone(b.p)=="outer" then return end
    if b.r.Position.Z<-150 then path(b,{{-32,-162},{-32,-20},{-8,-20},{0,0}})
    else to(b,0,0) end
    calm(4)
    for i,q in ipairs(M.RescueCells.FerryWaypoints) do if i==6 then calm(3) end;to(b,q.x,q.z) end
    check((b.p:GetAttribute("Flock") or "")=="","genuine empty ferry")
    trigger(b,prompt("main1_ferry"))
    check(Transit.zone(b.p)=="outer","actual free Outer arrival")
end
travel(A);travel(B)
local clientA=runScript("FireflyGladeClient",{player=A.p})
local clientB=runScript("FireflyGladeClient",{player=B.p})
runScript("OuterLife",{player=A.p})
local function stat(b)
    return {b.p:GetAttribute("Saved"),petState[b.p.Name].creditedDucks,petState[b.p.Name].tokens,b.p:GetAttribute("Score")}
end
local firstA,firstB=stat(A),stat(B)
local Reward=assert(server.cache.Rewards)
local function paid(b) return Reward.earned(b.p,"game:glade") end
local function tokens(b) return petState[b.p.Name].tokens end
local function unchanged(b,old)
    local now=stat(b);for i=1,#old do if i~=3 then check(now[i]==old[i],"Firefly must not employ rescue rewards "..i) end end
    check(tokens(b)==old[3]+paid(b) and paid(b)<=36 and paid(b)%3==0,"exact bounded private token reward")
end
local function get(b,n) return b.p:GetAttribute(n) or 0 end
local function inside(b) return b.p:GetAttribute("GladeIn")==true end
local function distance(at,x,z) return (at.X-x)^2+(at.Z-z)^2 end
local function nearest(b,skip,far)
    local best,d
    for i in pairs(F.unpack(board:GetAttribute("Flies"))) do
        local s=F.Spots[i];local q=distance(b.r.Position,s.x,s.z)
        if i~=skip and (not d or (if far then q>d else q<d)) then best,d=i,q end
    end
    return best,d
end
local function start(list)
    for _,b in ipairs(list) do to(b,0,440) end
    wait(3.3)
    for i,b in ipairs(list) do to(b,F.Pad.x+i-1.5,F.Pad.z) end
    check(board:GetAttribute("Go")>0 and board:GetAttribute("Waiting")==#list,"actual pad countdown")
    wait(F.Gather+.4)
    for _,b in ipairs(list) do check(inside(b),"actual team member") end
    check(board:GetAttribute("Level")==1,"actual level1")
end
local function hunt(list,maxSeconds)
    for n=1,maxSeconds*30 do
        if board:GetAttribute("Level")==0 then return n/30 end
        local skip
        for _,b in ipairs(list) do
            local i=nearest(b,skip,false);skip=i
            if i then b.path={{F.Spots[i].x,F.Spots[i].z}} end
        end
        tick()
    end
    error("game exceeded test window")
end
-- Actual physical footprint and static prop clearance of every ring.
for _,s in ipairs(F.Spots) do
    for i=0,15 do
        local a=i*math.pi/8
        local qx,qz=s.x+F.Reach*math.cos(a),s.z+F.Reach*math.sin(a)
        local hit=methods.Raycast(workspace,Vector3.new(qx,10,qz),Vector3.new(0,-8,0),{FilterDescendantsInstances={geometry.outer}})
        check(hit and math.abs(hit.Position.Y-6)<.02 and M.onWalkable("outer",qx,qz),"actual full ring support")
    end
end
-- Sample complete moving geometry, not just scatter-center assumptions.
local function clearance(root,label)
    for _,part in ipairs(root:GetDescendants()) do
        if part:IsA("BasePart") and part.Transparency<1 then
            local cf,size=part.CFrame,part.Size
            local hx=(math.abs(cf.r[1])*size.X+math.abs(cf.r[2])*size.Y+math.abs(cf.r[3])*size.Z)/2
            local hy=(math.abs(cf.r[4])*size.X+math.abs(cf.r[5])*size.Y+math.abs(cf.r[6])*size.Z)/2
            local hz=(math.abs(cf.r[7])*size.X+math.abs(cf.r[8])*size.Y+math.abs(cf.r[9])*size.Z)/2
            if cf.Y+hy>6.25 and cf.Y-hy<9.8 then
                for _,s in ipairs(F.Spots) do
                    local dx=math.max(0,math.abs(cf.X-s.x)-hx)
                    local dz=math.max(0,math.abs(cf.Z-s.z)-hz)
                    check(dx*dx+dz*dz>F.Reach^2,label.." ring intersects "..part.Name.." "..s.x..","..s.z)
                end
                for _,s in ipairs({F.Pad,F.Jar}) do
                    local dx=math.max(0,math.abs(cf.X-s.x)-hx)
                    local dz=math.max(0,math.abs(cf.Z-s.z)-hz)
                    check(dx*dx+dz*dz>s.r^2,label.." pad/jar intersects "..part.Name)
                end
            end
        end
    end
end
wait(2)
clearance(geometry.outer,"static")
for i=1,24 do clearance(workspace.OuterLife,"moving nature");wait(.25) end
-- Stepping off the pad cancels the countdown; no automatic entry.
to(A,F.Pad.x,F.Pad.z);wait(1);check(board:GetAttribute("Go")>0,"countdown started")
to(A,0,440);wait(.3);check(board:GetAttribute("Go")==0,"step-off cancels")
start({A})
check(A.p.PlayerGui.FireflyGlade.Enabled and not B.p.PlayerGui.FireflyGlade.Enabled,"peer UI not active")
local duration=hunt({A},400)
local solo=get(A,"GladeLevel")
check(solo>=1 and get(A,"GladeBest")==solo and board:GetAttribute("Best")==solo,"solo actually completes at least one level")
check(paid(A)==math.min(solo*3,36) and tokens(A)==firstA[3]+paid(A),"solo exact completed-level rewards")
check(paid(B)==0 and tokens(B)==firstB[3],"peer never received solo award")
print("actual solo",solo,get(A,"GladeCount"),math.floor(duration))
wait(6);check(not A.p.PlayerGui.FireflyGlade.Enabled,"result card clears")
-- Idle enrolled peer must not benefit from an actual team completion.
start({A,B});B.path=nil
local idleDuration=hunt({A},400)
check(get(A,"GladeLevel")>=1,"actual solo hunter in two-player group completed a level")
check(get(B,"GladeCount")==0 and paid(B)==0 and tokens(B)==firstB[3],"idle enrolled peer received no tokens")
print("actual idle peer denied",get(A,"GladeLevel"),math.floor(idleDuration))
-- Fresh unpaid B contributes a real catch to level1, then actually departs
-- before another player completes that same level. Membership and current
-- private accepted evidence must exclude B despite a legitimate earlier catch.
start({A,B})
A.path=nil
local bSpot=nearest(B,nil,false)
check(bSpot~=nil,"actual departing contributor spot")
to(B,F.Spots[bSpot].x,F.Spots[bSpot].z)
check(get(B,"GladeCount")>0 and board:GetAttribute("Level")==1 and paid(B)==0,"B contributed before departure")
B.path={{-22,M.Zones.outer.z}}
for _=1,6000 do
 if #B.path==0 then break end
 if board:GetAttribute("Caught")<F.need(1,2)-3 then
  local aSpot=nearest(A,nil,false)
  if aSpot then A.path={{F.Spots[aSpot].x,F.Spots[aSpot].z}} end
 else A.path=nil end
 tick()
 check(board:GetAttribute("Level")==1,"level completed before departing contributor left")
end
check(#B.path==0,"actual departing contributor reached ferry")
A.path=nil;wait(.09)
trigger(B,prompt("outer_ferry_back"))
check(Transit.zone(B.p)=="starter" and not inside(B) and board:GetAttribute("Level")==1,"actual contributor left before level completion")
local departureDuration=hunt({A},400)
check(get(A,"GladeLevel")>=1,"remaining actual participant completed level after departure")
check(paid(B)==0 and tokens(B)==firstB[3],"departed contributing peer was paid")
print("actual prior contributor departed before completion",get(A,"GladeLevel"),math.floor(departureDuration))
travel(B)

start({A,B});check(board:GetAttribute("Need")==F.need(1,2),"real team goal")
duration=hunt({A,B},400)
check(get(A,"GladeLevel")==get(B,"GladeLevel") and get(A,"GladeLevel")>=1 and get(A,"GladeCount")>0 and get(B,"GladeCount")>0,"actual both-player catches and levels")
check(paid(B)>0 and paid(B)<=math.min(get(B,"GladeLevel")*3,36),"active peer earned only completed levels")
unchanged(A,firstA);unchanged(B,firstB)
print("actual team",get(A,"GladeLevel"),get(A,"GladeCount"),get(B,"GladeCount"),paid(A),paid(B))
-- One leaves map through real free return; teammate continues. No peer grants.
start({A,B})
local departingPaid=paid(B)
to(B,-22,M.Zones.outer.z);trigger(B,prompt("outer_ferry_back"))
check(Transit.zone(B.p)=="starter" and not inside(B) and inside(A),"actual departure removes only that player")
check(not B.p.PlayerGui.FireflyGlade.Enabled,"departed map has no Firefly UI")
A.path=nil
wait(F.Time+1)
check(board:GetAttribute("Level")==0,"remaining team times out")
check(paid(B)==departingPaid,"departed peer received no later award")
-- Actual unsupported warp to a distant firefly cannot count.
start({A})
local i,d=nearest(A,nil,true);check(i and d>20^2,"distant warp probe")
local before=get(A,"GladeCount")
A.path=nil;A.r.CFrame=CFrame.new(F.Spots[i].x,9,F.Spots[i].z);tick();tick()
check(get(A,"GladeCount")==before,"rejected warp caught a firefly")
local i=nearest(A,nil,true)
if i then A.r.CFrame=CFrame.new(F.Spots[i].x,60,F.Spots[i].z);tick();tick() end
check(get(A,"GladeCount")==before,"air warp caught a firefly")
wait(F.Time+2)
unchanged(A,firstA);unchanged(B,firstB)
clientA.Destroying:Fire();clientB.Destroying:Fire()
check(not A.p.PlayerGui:FindFirstChild("FireflyGlade") and not B.p.PlayerGui:FindFirstChild("FireflyGlade"),"actual destruction clears UI")
print("PASS Firefly real solo/team bounded rewards, idle and departed peers denied, physical rescue stats unchanged")
