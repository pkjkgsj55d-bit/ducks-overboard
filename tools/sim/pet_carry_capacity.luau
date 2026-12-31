-- Actual Dock/PetService, two players with real purchase and bank actions.
-- Capacity-specific deterministic safety fixture only: disable wave/gold schedule
-- so a 30-spot full trip can be exercised without unrelated hazard timing.
-- Unmodified wave scripts are tested separately (larger_wave_clearance etc).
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
            if M.onWalkable("starter",from.X,from.Z) and from.Y>=6 and from.Y+ray.Y<=6 then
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
serve("MapExpansion");serve("Dock");serve("MapTransit");serve("SecretObbyCourse");step(1/30)
local C=assert(server.cache.Config)
local I=assert(server.cache.PetInventoryPolicy)
local Pet=assert(server.cache.PetService)
local Cap=assert(server.cache.CarryCapacity)
C.wave=function() return nil,999,0 end
C.golden=function() return nil,999,0 end
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local function new(name)
    local p,r,h=addPlayer(name,320,568,2)
    r.CFrame=CFrame.new(M.Hub.spawn.x,9,M.Hub.spawn.z)
    Players.PlayerAdded:Fire(p); wait(.18)
    return {p=p,r=r,h=h,name=name}
end
local A,B=new("A"),new("B")
-- Actual four-map builder is larger; wait boundedly for the same authority.
for _=1,90 do
    local g=workspace:FindFirstChild("MapExpansionPreview")
    if g and g:GetAttribute("PortalsWired")==true then break end
    step(1/30)
end
wait(.2)
local function ck(value,msg) assert(value,"CARRY CAPACITY "..msg.." @"..clock) end
local function flock(b) local n=0; for _ in (b.p:GetAttribute("Flock") or ""):gmatch("[^,]+") do n+=1 end;return n end
local function count(b) return b.p:GetAttribute("CarryLimit") end
local function state(b) return petState[b.name] end
local function walk(b,x,z)
    for _=1,1200 do
        local p=b.r.Position
        local dx,dz=x-p.X,z-p.Z
        local d=math.sqrt(dx*dx+dz*dz)
        local nx=if d>.6 then p.X+dx/d*.6 else x
        local nz=if d>.6 then p.Z+dz/d*.6 else z
        b.r.CFrame=CFrame.new(nx,9,nz)
        b.r.AssemblyLinearVelocity=Vector3.new((nx-p.X)*30,0,(nz-p.Z)*30)
        step(1/30)
        if math.abs(b.r.Position.X-x)<.05 and math.abs(b.r.Position.Z-z)<.05 then wait(.09);return end
    end
    error("walk failed target="..x..","..z.." at="..b.r.Position.X..","..b.r.Position.Z)
end
local function action(b,...)
    context={player=b.p};Rep.Dock.PetAction:FireServer(...);context=nil;wait(.2)
end
local function arc(b,from)
    local dir=C.Lanes[from]
    walk(b,dir.x*22,dir.z*22)
    for i=1,6 do
        local angle=(from-1)*math.pi/2+i*math.pi/12
        walk(b,22*math.sin(angle),-22*math.cos(angle))
    end
end
local function visit(b,start,max)
    for i=start,max do
        local s=C.Spots[i]
        if i>1 and i%6==1 then arc(b,(i-1)/6) end
        walk(b,s.x,s.z)
    end
end
local function home(b,lane)
    -- Straight return via lane center avoids leaving the existing deck.
    local dir=C.Lanes[lane]
    local v=b.r.Position
    local along=v.X*dir.x+v.Z*dir.z
    walk(b,dir.x*along,dir.z*along)
    walk(b,0,0)
end
ck(count(A)==30 and count(B)==30,"base thirty each")
for id,def in pairs(server.cache.PetCatalog.Pets) do ck(def.duckMultiplier==Cap.speciesBps(id,"Normal")/10000,"actual catalog species matches pure policy") end
ck(state(A).carryLevel==0 and state(A).carryCapacity==30 and state(A).carryUpgradeCost==50 and state(A).carryNextCapacity==31,"real initial upgrade state")
action(A,"CarryUpgrade",0)
ck(state(A).carryLevel==0 and state(A).creditedDucks==0,"unaffordable upgrade rejected")
action(A,"CarryUpgrade",50,0)
action(A,"CarryUpgrade",1);action(A,"CarryUpgrade","0");action(A,"CarryUpgrade",-1)
ck(state(A).carryLevel==0,"forged price and level ignored")
walk(A,106,-192);walk(A,106,-182)
math.randomseed(3)
action(A,"Hatch","harbor");wait(1.3)
local species;for id in pairs(state(A).owned) do species=id end
ck(species=="sproutling","real source hatch")
action(A,"Equip",species)
ck(count(A)==30 and count(B)==30,"equipped pet cannot raise carry")
ck(state(A).speciesMultiplier==1.3 and (state(A).eventMultiplier==1 or state(A).eventMultiplier==250),"actual equipped species factor")
walk(A,106,-192);walk(A,0,-192)
for _,b in ipairs({A,B}) do
    walk(b,-32,-162);walk(b,-32,-20);walk(b,-8,-20);walk(b,0,0)
    ck(flock(b)==0,"hub safe spine leaves flock empty")
end
B.p:SetAttribute("CarryLimit",120);wait(.12)
ck(count(B)==30,"wrong mirror overwritten")
-- Visit genuine old/new spots along each dry pier; side offsets are approached
-- orthogonally from the supported centerline. Cross piers only outside bank.
local function collect(b,target)
    local lastLane=1
    for lane,dir in ipairs(C.Lanes) do
        lastLane=lane
        if lane>1 then arc(b,lane-1) end
        for i,s in ipairs(C.Spots) do
            if i<=C.LegacySpotCount and s.lane==lane then
                local along=s.x*dir.x+s.z*dir.z
                walk(b,dir.x*along,dir.z*along)
                walk(b,s.x,s.z)
                if flock(b)>=target then return lastLane end
                walk(b,dir.x*along,dir.z*along)
            end
        end
    end
    error("insufficient real spots for target "..target.." got "..flock(b))
end
local function realBank(b,lane,yesPet,expectedN)
    local t0,c0,s0=state(b).tokens,state(b).creditedDucks,b.p:GetAttribute("Saved")
    local oldFactor=state(b).duckMultiplier
    local before=state(b).lifetimeCreditedDucks
    ck(flock(b)==expectedN,"real flock exact")
    local worth=21+(expectedN-6)*6
    ck(b.p:GetAttribute("Worth")==worth,"physical XP unchanged by multipliers")
    home(b,lane)
    local earned=state(b).creditedDucks-c0
    ck(flock(b)==0 and b.p:GetAttribute("Saved")==s0+expectedN,"physical bank exact once")
    ck(state(b).tokens==t0+8*expectedN,"tokens physical only")
    ck(earned==math.floor(oldFactor*expectedN+.00001) or earned==math.ceil(oldFactor*expectedN-.00001),"actual multiplied bank integer credits")
    ck(state(b).lifetimeCreditedDucks==before+earned,"wallet earned lifetime")
    print("BANK",b.name,expectedN,oldFactor,earned)
end
local lane=collect(A,30)
ck(flock(A)==30,"base thirty real captures")
-- Actual physical cap cannot be raised by a remote or mirror.
A.p:SetAttribute("CarryLimit",120);wait(.12)
ck(count(A)==30,"A mirror repaired")
realBank(A,lane,true,30)
wait(8)
-- B has no pets. Same physical trip produces no multiplier and keeps independent cap.
local lane=collect(B,30);realBank(B,lane,false,30)
ck(state(B).creditedDucks==30 and state(B).carryLevel==0,"independent other player")
-- Four genuine banks fund the first *and next* upgrade, ensuring stale
-- replay denial is not explained by insufficient money for the next level.
for _=1,3 do
    wait(8)
    local lane=collect(A,30);realBank(A,lane,true,30)
end
local c0,t0,l0=state(A).creditedDucks,state(A).tokens,state(A).lifetimeCreditedDucks
ck(c0>=50,"earned wallet enough")
action(A,"CarryUpgrade",0)
ck(state(A).carryLevel==1 and count(A)==31 and state(A).carryNextCapacity==33,"actual first upgrade")
ck(state(A).creditedDucks==c0-50 and state(A).tokens==t0 and state(A).lifetimeCreditedDucks==l0,"debit wallet only")
ck(count(B)==30,"other capacity unchanged")
-- Rapid duplicate calls: second arrives within existing .15 sec server throttle.
local earlier,afterDebit=state(A).carryLevel,state(A).creditedDucks
ck(afterDebit>=state(A).carryUpgradeCost,"stale-quote test can afford next tier")
context={player=A.p};Rep.Dock.PetAction:FireServer("CarryUpgrade",0);Rep.Dock.PetAction:FireServer("CarryUpgrade",0);context=nil;wait(.2)
ck(state(A).carryLevel==earlier and state(A).creditedDucks==afterDebit,"same-frame duplicate quote cannot buy next")
wait(2.1);action(A,"CarryUpgrade",0)
ck(state(A).carryLevel==earlier and state(A).creditedDucks==afterDebit,"delayed old quote cannot buy next")
action(A,"CarryUpgrade",2)
ck(state(A).carryLevel==earlier and state(A).creditedDucks==afterDebit,"future quote cannot buy next")
ck(state(A).message=="Carry upgrade: quote changed; review again","explicit stale quote reason")
action(A,"CarryUpgrade",1)
ck(state(A).carryLevel==2 and count(A)==33 and state(A).creditedDucks==afterDebit-100,"fresh valid quote buys exactly one next tier")
local purchased=count(A);ck(purchased>=31,"purchase retained")
action(A,"Equip","")
ck(count(A)==purchased and state(A).speciesMultiplier==1,"unequip neither reduces cap nor keeps pet credit multiplier")
wait(8)
local lane=collect(A,purchased)
ck(flock(A)>30,"actual upgraded over-30 physical captures")
realBank(A,lane,false,purchased)
ck(count(A)==purchased and count(B)==30,"independent final capacity")
print("Actual carry upgrade: real hatch, two players, wallet debit, mirror/forgery/race rejection, actual over-30 capture and separate physical/XP/tokens/credits")
