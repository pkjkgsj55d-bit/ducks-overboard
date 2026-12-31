-- Actual Dock/PetService/client Lookout, two players with real actions.
-- Capacity-specific deterministic safety fixture only: disable wave/gold schedule
-- so a 24-spot full trip can be exercised without unrelated hazard timing.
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
    local ctx={player=p}
    runScript("Lookout",ctx);setSize(p.PlayerGui.Lookout,320,568)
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
local function attrText(b,name)
    for _,o in ipairs(b.p.PlayerGui.Lookout:GetDescendants()) do if o.Name==name then return o end end
    error("missing actual HUD "..name)
end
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
ck(count(A)==6 and count(B)==6,"base six each")
-- A genuinely walks from the new spawn to the actual east egg district.
-- The fixture retains physical traversal and exact proximity validation.
walk(A,106,-192);walk(A,106,-182)
-- A genuinely hatches/equips one owned pet through actual remotes. The
-- strict mock's Random.new delegates to process-global math.random, so make
-- this capacity fixture repeatable across independent Luau processes.
-- Four documented seeds exercise genuine scoop companions and a multi-phase
-- Mythic cast; the real hatch still rolls and charges once.
local hatchSeed=({3,4,5,1})[(SEED-1)%4+1]
math.randomseed(hatchSeed)
action(A,"Hatch","harbor")
wait(1.3)
local species;for id in pairs(state(A).owned) do species=id end
ck(species=="sproutling" or species=="lantern" or species=="tidecrab" or species=="leviathan","actual earned deterministic hatch")
print("actual capacity skill hatch",hatchSeed,species)
action(A,"Equip",species)
local bonus=Cap.bonus(server.cache.PetCatalog.Pets[species].rarity,"Normal")
ck(count(A)==6+bonus and count(B)==6,"private equipped capacity")
ck(attrText(A,"CarryPetBonus").Text=="PETS +"..bonus,"real bonus copy")
-- Both players traverse the exact safe hub spine to the original rescue bank;
-- no teleports, incidental pickups, or changes to the capacity proof fixture.
walk(A,106,-192);walk(A,0,-192)
for _,b in ipairs({A,B}) do
    walk(b,-32,-162);walk(b,-32,-20);walk(b,-8,-20);walk(b,0,0)
    ck(flock(b)==0,"hub safe spine leaves flock empty")
end
-- A false client mirror cannot grant capacity; no ownership transfer.
B.p:SetAttribute("CarryLimit",24);wait(.12)
ck(count(B)==6,"wrong mirror overwritten")
visit(A,1,6)
ck(flock(A)==6,"six actual original physical captures before skill")
-- The real PetService fast path previously stopped at six even with verified
-- equipped capacity. Use an original seam-safe new Poppy beach duck within
-- the actual aim radius; keep the genuine earned pet, no skill fixture grant.
local skillTarget=C.Spots[29]
ck(skillTarget.lane==1,"actual appended Poppy skill target")
local targetAim=Vector3.new(skillTarget.x,9,skillTarget.z)
action(A,"Skill",targetAim)
if species=="leviathan" then
    ck(flock(A)==6,"actual Mythic orbit starts without premature pickup")
    wait(2.6)
    action(A,"Commit",targetAim)
end
ck(flock(A)>6,"actual owned skill captures beyond former base-six early return")
visit(A,7,6+bonus)
ck(flock(A)==6+bonus,"actual captures reach equipped capacity")
local cap=count(A)
action(A,"Equip","")
ck(count(A)==6 and flock(A)==cap,"unequip preserves carried flock")
ck(attrText(A,"RescueCarryCount").Text=="WITH YOU  "..cap.."/6","overflow count displayed")
ck(attrText(A,"CarryPetBonus").Text=="BANK FIRST","overflow bank-first copy")
local blocked=C.Spots[cap+1];walk(A,blocked.x,blocked.z)
ck(flock(A)==cap,"overflow blocks new physical capture")
local tokens,credits,physical=state(A).tokens,state(A).creditedDucks,A.p:GetAttribute("Saved")
home(A,2)
ck(flock(A)==0 and A.p:GetAttribute("Saved")==physical+cap,"actual overcap bank once")
ck(state(A).tokens==tokens+8*cap and state(A).creditedDucks==credits+cap,"exact physical bank token/credit")
ck(attrText(A,"CarryCapacityMeter").Visible==false,"ordinary six icons restored")
-- B retains original independent cap and physical bank.
visit(B,1,6)
local over=C.Spots[7];arc(B,1);walk(B,over.x,over.z)
ck(flock(B)==6,"base player denied seventh")
local b0=state(B).tokens
home(B,2);ck(B.p:GetAttribute("Saved")==6 and state(B).tokens==b0+48,"base real six bank")
-- Test-only imported private validated loadout; no production state injection,
-- developer remote or public equipment forge. Economy remains owned state.
-- Real capture and bank must traverse all existing 24 physical spots.
local oldEvidence=Pet.zoneEvidence
local equipped={}
for _,id in ipairs({"leviathan","jackal","moth","hydra"}) do
    local key=I.key(id,"Normal","Prismatic")
    equipped[key]={species=id,tier="Prismatic",variant="Normal",count=1}
end
local slots={};for key in pairs(equipped) do table.insert(slots,key) end;table.sort(slots)
local fixture=false
Pet.zoneEvidence=function(pl)
    local e=oldEvidence(pl)
    if fixture and pl==A.p and e then
        local f=table.clone(e)
        f.inventory={version=2,stacks=equipped,slots=slots,receipts={}}
        return f
    end
    return e
end
wait(12)
fixture=true;wait(.2)
ck(count(A)==24 and count(B)==6,"four verified fused slots capped24")
visit(A,1,24)
ck(flock(A)==24,"actual all 24 spot captures")
ck(attrText(A,"RescueCarryCount").Text=="WITH YOU  24/24","actual max UI count")
ck(attrText(A,"CarryPetBonus").Text=="PETS +18","actual max UI bonus")
ck(A.p:GetAttribute("Worth")==129,"actual physical XP preview max")
local meter=attrText(A,"CarryCapacityMeter")
-- Mock does not propagate AbsoluteSize down nested frames; inspect actual layout offsets.
local held=attrText(A,"RescueCarryCount")
local safe=attrText(A,"RepairSafeCounter")
ck(meter.Size.X.Offset>0 and meter.Position.X.Offset>=held.Position.X.Offset+held.Size.X.Offset+4
    and meter.Position.X.Offset+meter.Size.X.Offset<=safe.Position.X.Offset-4,"non-overlap narrow viewport meter")
local t0,c0,s0=state(A).tokens,state(A).creditedDucks,A.p:GetAttribute("Saved")
home(A,4)
ck(flock(A)==0 and A.p:GetAttribute("Saved")==s0+24,"actual maximum physical bank")
ck(state(A).tokens==t0+192 and state(A).creditedDucks==c0+24,"exact maximum wallet/token bank")
local got=false
for _,e in ipairs(events) do if e.to=="A" and e[1]=="Home" and e[2]==24 then got=true;ck(e[3]==129 or e[3]==258,"exact score or crew multiplier only") end end
ck(got,"maximum actual Home feedback")
fixture=false;wait(.12)
ck(count(A)==6 and count(B)==6,"private evidence removal returns base")
print("Actual carry capacity: two players, genuine equip/unequip overflow, 6 and 24 real banks, imported high-tier proof, HUD, credits/tokens/XP pass")
