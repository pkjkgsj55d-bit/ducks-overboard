-- Real generated static hub + Dock/PetService/MapTransit/FirstTrail, in strict Roblox mock.
-- No production authority bypass and no seeded tokens/profile.
assert(SRC.Dock and SRC.MapExpansion and SRC.MapTransit and #HARBOR>0)
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","MapTransitRules","JumpProgressionPolicy","JumpWaveRules","OuterRescueRoute","StormglassRescueRoute","Main1HazardRules","SecretObby","FirstTrail"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local C=assert(loadstring(SRC.Config))()
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local haul=Instance.new("Model");haul.Name="Harbor";haul.Parent=workspace
local groups={}
local spawnPos
for _,h in ipairs(HARBOR) do
    local group=groups[h[1]]
    if not group then group=Instance.new("Model");group.Name=h[1];group.Parent=haul;groups[h[1]]=group end
    local p=Instance.new(h[3]);p.Name=h[2]
    p.Size=Vector3.new(unpack(h[4]))
    local f=h[5]
    p.CFrame=CFrame.fromMatrix(Vector3.new(f[1],f[2],f[3]),Vector3.new(f[4],f[7],f[10]),Vector3.new(f[5],f[8],f[11]),Vector3.new(f[6],f[9],f[12]))
    p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
    if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
    p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13]
    p.Parent=group
    if h[3]=="SpawnLocation" then assert(not spawnPos);spawnPos=p.Position end
end
assert(spawnPos and spawnPos.Z==M.Hub.spawn.z and spawnPos.X==M.Hub.spawn.x)
-- Raycast against actual generated BaseParts, not an omnipresent support mock.
RaycastParams={new=function() return {} end}
local cachedHarborSupport={}
for _,p in ipairs(haul:GetDescendants()) do
    if p:IsA("BasePart") and p.CanCollide and p.CanQuery then table.insert(cachedHarborSupport,p) end
end
assert(#cachedHarborSupport==47) -- original39 plus six real ferry deck rectangles
local ferrySolids=0
for _,part in ipairs(haul.FerryBypass:GetDescendants()) do
 if part:IsA("BasePart") and part.CanCollide and part.CanQuery then ferrySolids+=1 end
end
assert(ferrySolids==6)
function methods.Raycast(_,from,ray,params)
    local best=nil
    for _,model in ipairs(params.FilterDescendantsInstances) do
        for _,p in ipairs(if model==haul then cachedHarborSupport else model:GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
                local px,pz=from.X-p.Position.X,from.Z-p.Position.Z
                local s,c=p.Size,p.CFrame
                local top,inside
                if p:IsA("Part") and p.Shape==Enum.PartType.Cylinder then
                    top=p.Position.Y+s.X/2;inside=px^2+pz^2<=(s.Y/2)^2+1e-6
                else
                    local rr=c.r
                    local lx=px*rr[1]+pz*rr[7]
                    local lz=px*rr[3]+pz*rr[9]
                    top=p.Position.Y+(math.abs(rr[4])*s.X+math.abs(rr[5])*s.Y+math.abs(rr[6])*s.Z)/2
                    inside=math.abs(lx)<=s.X/2+1e-6 and math.abs(lz)<=s.Z/2+1e-6
                end
                if inside and top<=from.Y and top>=from.Y+ray.Y and (not best or top>best.Position.Y) then
                    best={Instance=p,Position=Vector3.new(from.X,top,from.Z)}
                end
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
local function check(ok,why) assert(ok,"MAIN SPAWN HUB SIM FAILED: "..why.." @"..clock) end
serve("MapExpansion");serve("Dock");serve("MapTransit")
local function once(n)
    local p,r,h=addPlayer(n,844,390,2)
    r.CFrame=CFrame.new(spawnPos.X,9,spawnPos.Z)
    Players.PlayerAdded:Fire(p)
    return {p=p,r=r,h=h}
end


assert(#HARBOR>0)
local A,B=once("A"),once("B")
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,180 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
wait(.3)
local Evidence=server.cache.AcceptedMovementEvidence
local C=assert(server.cache.Config)
local K=assert(server.cache.CarryCapacity)
local L=M.RescueCells
assert(#C.Spots==423 and C.Limit==30 and K.Max==120)
-- Capacity-specific test fixture disables waves/gold only. Their original
-- full native-independent suites are separately required, never bypassed in shipped source.
C.wave=function() return nil,999,0 end
C.golden=function() return nil,999,0 end
local function ck(v,msg) assert(v,"INDEPENDENT EXPANDED CARRY "..msg.." @"..clock) end
local function flock(b) local n=0; for _ in (b.p:GetAttribute("Flock") or ""):gmatch("[^,]+") do n+=1 end; return n end
local function state(b) return petState[b.p.Name] end
local function count(b) return b.p:GetAttribute("CarryLimit") end
local function action(b,...)
 context={player=b.p};Rep.Dock.PetAction:FireServer(...);context=nil;wait(.2)
end
local function walk(b,x,z)
 for _=1,6500 do
  local p=b.r.Position;local dx,dz=x-p.X,z-p.Z;local d=(dx*dx+dz*dz)^.5
  if d<.06 then wait(.1);local e=Evidence.read(b.p);ck(e and e.supported and e.supportKind=="deck","actual accepted support "..x..","..z);return end
  local go=math.min(d,18/30)
  b.r.CFrame=CFrame.new(p.X+dx/d*go,9,p.Z+dz/d*go)
  b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
  step(1/30)
 end
 error("walk failed "..x..","..z.." at "..b.r.Position.X..","..b.r.Position.Z)
end
local function path(b,points) for _,q in ipairs(points) do walk(b,q[1],q[2]) end end
local function named(root,n)
 for _,d in ipairs(root:GetDescendants()) do if d.Name==n then return d end end
 error("missing actual UI "..n)
end
print("READY ACTUAL SETUP")
ck(count(A)==30 and count(B)==30,"actual initial private cap")
path(A,{{106,-192},{106,-182}})
math.randomseed(55)
action(A,"Hatch","harbor");wait(1.3)
ck(state(A).owned.oracle==1,"actual genuine Oracle hatch")
print("ACTUAL ORACLE HATCH")
action(A,"Equip","oracle")
ck(state(A).speciesMultiplier==10000 and state(A).eventMultiplier==1,"actual Oracle normal multiplier")
path(A,{{106,-192},{0,-192},{-32,-162},{-32,-20},{-8,-20},{0,0}})
ck(flock(A)==0,"actual hub route starts empty")
-- Existing pickup-free route proven by the authored expanded geometry fixture.
path(A,{{19,-5.7},{47,-5.7},{49,0},{61,0},{64,-5.7},{102,-5.7},{126,0},{180,0}})
ck(flock(A)==0,"old dock route empty")
print("ACTUAL EXPANDED BRIDGE ARRIVAL")
local function bank(b,cell,physical,credit)
 local saved=b.p:GetAttribute("Saved");local tok=state(b).tokens;local wallet=state(b).creditedDucks;local lifetime=state(b).lifetimeCreditedDucks
 ck(flock(b)==physical and b.p:GetAttribute("Worth")==21+(physical-6)*6,"physical worth pre-bank")
 walk(b,cell.x,cell.z)
 ck(flock(b)==0 and b.p:GetAttribute("Saved")==saved+physical,"one real physical bank")
 ck(state(b).tokens==tok+physical*8 and state(b).creditedDucks==wallet+credit and state(b).lifetimeCreditedDucks==lifetime+credit,"exact separated bank values")
 wait(.3);ck(b.p:GetAttribute("Saved")==saved+physical and state(b).tokens==tok+physical*8,"no bank replay")
 print("REAL EXPANDED BANK",physical,credit,"cell",cell.id)
end
-- Route around the perimeter, not through local banking circles. Entry/exit
-- is along continuous z0 bridge and each bank stays avoided unless deliberate.
local function collectCell(b,cell,target,exit)
 local mid=cell.near and -52 or 10
 local side=nil
 local route=L.starterSpots(cell)
 for _,spot in ipairs(route) do
  if flock(b)>=target then break end
  local sign=if spot.x<cell.x then -1 else 1
  local edge=cell.x+sign*45.5
  if side~=sign then
   if side then walk(b,cell.x+side*45.5,mid) else walk(b,cell.x,if cell.near then mid else 0) end
   walk(b,edge,mid);side=sign
  end
  walk(b,edge,spot.z);walk(b,spot.x,spot.z);walk(b,edge,spot.z)
 end
 if exit then
  ck(side~=nil,"visited cell")
  walk(b,cell.x+side*45.5,mid);if not cell.near then walk(b,cell.x+side*45.5,0) end
 end
 return side
end
local first=L.StarterCells[6]
ck(first.x==180 and first.z==58,"authored first cell")
for i=1,4 do
 wait(8);walk(A,180,0)
 collectCell(A,first,30,false)
 print("ACTUAL COLLECT30",i,flock(A))
 bank(A,first,30,300000)
end
ck(state(A).creditedDucks==1200000 and state(A).lifetimeCreditedDucks==1200000,"earned Oracle funding no seeded data")
local physical=A.p:GetAttribute("Saved");local xp=A.p:GetAttribute("Score");local tokens=state(A).tokens
local spent=0
for level=0,49 do
 local cost=50+25*level*(level+1);local before=state(A).creditedDucks
 action(A,"CarryUpgrade",level);spent+=cost
 ck(state(A).carryLevel==level+1 and count(A)==30+math.floor((level+1)*90/50),"actual purchased private level")
 ck(state(A).creditedDucks==before-cost and state(A).lifetimeCreditedDucks==1200000,"only spendable wallet debit")
 ck(state(A).tokens==tokens and A.p:GetAttribute("Saved")==physical and A.p:GetAttribute("Score")==xp,"physical XP tokens unchanged")
 ck(count(B)==30,"other player cap unchanged")
 if level%10==0 then action(A,"CarryUpgrade",level);ck(state(A).carryLevel==level+1 and state(A).creditedDucks==before-cost,"funded stale quote denied") end
end
ck(spent==1043750 and count(A)==120 and state(A).creditedDucks==156250 and not state(A).carryUpgradeAvailable,"exact all50")
print("ACTUAL PURCHASE ALL50",count(A),spent)
action(A,"CarryUpgrade",50);action(A,"CarryUpgrade",49)
ck(state(A).creditedDucks==156250 and count(A)==120,"max/stale no debit")
action(A,"Equip","");ck(count(A)==120 and state(A).speciesMultiplier==1,"unequip leaves capacity")
wait(8);walk(A,180,0)
-- 47+47+26 genuine distinct physical pickups, no earlier bank.
local order={L.StarterCells[6],L.StarterCells[7],L.StarterCells[5]}
for i,cell in ipairs(order) do
 local target=if i==1 then 47 elseif i==2 then 94 else 120
 if i==2 then
  -- Actual 36-wide cell7 causeway, no positional grants or water crossing.
  path(A,{{200,0},{200,-52}})
 elseif i==3 then
  -- Actual adjoining continuous northern coast shares its south rim;
  -- stay on it rather than cross either local bank while full.
  walk(A,100,-52)
 end
 collectCell(A,cell,target,i<3)
 print("ACTUAL COLLECT CELL",i,flock(A))
 ck(flock(A)==target,"full physical count after cell "..i)
 ck(A.p:GetAttribute("Saved")==physical,"no incidental bank")
 local held=0;local bits=A.p:GetAttribute("Taken")
 for id,site in ipairs(C.Spots) do
  if site.cell==cell.id and bits:sub(id,id)=="2" then held+=1 end
 end
 ck(held==(if i==3 then 26 else 47),"exact distinct cell receipts "..cell.id.." count "..held)
end
local last=order[3]
ck(flock(A)==120 and count(A)==120,"actual complete 120 physical flock")
-- Actual client receives the actual server's authoritative PetState.
local ctx={player=A.p}
runScript("Lookout",ctx);setSize(A.p.PlayerGui.Lookout,320,568)
local moduleParent={};function moduleParent:WaitForChild(n) assert(SRC[n]);return {__mod=n,Parent=self} end
local ui=assert(loadstring(SRC.UpgradeClient,"UpgradeClient"));local uenv=envFor(ctx,"UpgradeClient",{Parent=moduleParent,Destroying=signal()})
uenv.os=table.clone(os);uenv.os.clock=function() return clock end
setfenv(ui,uenv);resume(coroutine.create(ui),ctx)
local up=A.p.PlayerGui.UpgradeGui;setSize(up,320,568)
action(A,"State");wait(.3)
ck(A.p:GetAttribute("LocalCarryUpgradeLevel")==50 and named(A.p.PlayerGui.Lookout,"CarryPetBonus").Text=="CARRY LV 50","actual final PetState/HUD level")
ck(named(A.p.PlayerGui.Lookout,"RescueCarryCount").Text=="WITH YOU  120/120","actual true full HUD")
local taken=A.p:GetAttribute("Taken")
local blocked
for i,site in ipairs(C.Spots) do if site.cell==last.id and taken:sub(i,i)=="0" then blocked=site;break end end
ck(blocked~=nil,"available 121st site")
local sgn=if blocked.x<last.x then -1 else 1
local current=if A.r.Position.X<last.x then -1 else 1
local mid=last.near and -52 or 10
walk(A,last.x+current*45.5,mid);walk(A,last.x+sgn*45.5,mid);walk(A,last.x+sgn*45.5,blocked.z);walk(A,blocked.x,blocked.z)
ck(flock(A)==120 and A.p:GetAttribute("Saved")==physical,"121st real spot denied without bank")
bank(A,last,120,120)
ck(state(A).creditedDucks==156370 and state(A).lifetimeCreditedDucks==1200120 and A.p:GetAttribute("Saved")==240,"final exact genuine full120 bank")
ck(A.p:GetAttribute("CarryLimit")==120 and B.p:GetAttribute("Saved")==0 and count(B)==30,"private independent final")
print("INDEPENDENT FULL120: true authored support, Oracle-earned 1.2M and all50 upgrades, PetState/HUD level, 120 distinct physical sites, full bank once, 121 denied, unequip retained")
