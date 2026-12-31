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
local A,B=new("A"),new("B")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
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
local function gateStatus(id)
 for _,d in ipairs(geometry[id]:GetDescendants()) do if d:IsA("TextLabel") and d.Name=="GateStatus" then return d.Text end end
end
check(gateStatus("main2_gate")=="400 physical / level 10 / jump 4 / 3 certificates / prestige 1" and main2.ObjectText=="400 rescues / 3 certificates","actual earned gate copy")
check(gateStatus("main1_ferry")=="Free travel / bank first" and gateStatus("outer_ferry_back")=="Free travel / bank first" and gateStatus("storm_return")=="Free travel / bank first","actual free return labels")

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



-- Independently exercise actual accepted first rescue and real first hatch.
-- No injected tokens, HasPet, Saved or profile records.
local p,r=A.p,A.r
local C=server.cache.Config or assert(loadstring(SRC.Config))()
local E=server.cache.AcceptedMovementEvidence
local initial=petState[p.Name].tokens
check(initial==40 and p:GetAttribute("Saved")==0 and not p:GetAttribute("HasPet"),"actual new earned-practice state")
local script=runScript("FirstTrailClient",{player=p})
local trail=workspace:FindFirstChild("FirstTrail")
check(trail~=nil,"actual local trail")
local function follow(limit,done)
    local from=clock
    while clock-from<limit do
        if done() then return clock-from end
        local parts=trail:GetChildren()
        local to=nil
        for i=1,18,2 do
            if parts[i].Transparency<1 then to=parts[i].CFrame.Position;break end
        end
        if not to and parts[19].Transparency<1 then to=parts[19].CFrame.Position end
        if to then
            local at=r.Position
            local dx,dz=to.X-at.X,to.Z-at.Z
            local d=math.sqrt(dx*dx+dz*dz)
            if d>.3 then
                local go=math.min(d,18/30)
                r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
                r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
            end
        end
        step(1/30)
    end
    error("actual trail led nowhere",0)
end
-- Previously stale guide after a 15-second wait. Here followed actual fresh arrows.
wait(15)
local beforeWave=eventCount(A,"Wave")
local beforeSplash=eventCount(A,"Splash")
local found=follow(20,function()return (p:GetAttribute("Flock") or "")~="" end)
check(E.read(p) and E.read(p).supportKind=="deck","actual accepted physical pickup")
local home=follow(20,function()return p:GetAttribute("Saved")>0 end)
check(eventCount(A,"Wave")==beforeWave and eventCount(A,"Splash")==beforeSplash,"first guided rescue no wave or splash")
local physical=p:GetAttribute("Saved")
check(physical==1 and petState[p.Name].tokens==initial+physical*8,"first bank exact earned tokens")
wait(.1)
local tokenBefore=petState[p.Name].tokens
follow(60,function() local q=r.Position;return (q.X-106)^2+(q.Z+182)^2<4 end)
check(E.read(p) and E.read(p).supported and E.read(p).zone=="starter","actual accepted egg arrival")
check((p:GetAttribute("Flock") or "")=="","safe return bridge avoids accidental recollection")
context={player=p};Rep.Dock.PetAction:FireServer("Hatch","harbor");context=nil
wait(.7)
check(p:GetAttribute("HasPet")==true and petState[p.Name].tokens==tokenBefore-40,"actual first hatch debit and pet ownership")
local count=0 for _,n in pairs(petState[p.Name].owned) do if n then count+=1 end end
check(count==1,"exact one actual hatched species")
check(not workspace:FindFirstChild("FirstTrail"),"actual owned pet makes guide cleanup")
check(p:GetAttribute("Saved")==physical,"hatch no physical change")
check(petState[B.p.Name].tokens==40 and not B.p:GetAttribute("HasPet"),"second player state unaffected")
print("PASS actual FirstTrail wait15, accepted first rescue",found,"home",home,"earned bank",physical,"real Harbor hatch40, cleanup and independent peer")
