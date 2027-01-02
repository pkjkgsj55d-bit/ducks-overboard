-- Real generated static hub + Dock/PetService/MapTransit/FirstTrail, in strict Roblox mock.
-- No production authority bypass and no seeded tokens/profile.
assert(SRC.Dock and SRC.MapExpansion and SRC.MapTransit and #HARBOR>0)
VERBOSE=false
clock=8000 -- actual server UTC 9000: Slime Rain
Random.new=function() return {NextInteger=function() return 1 end} end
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
assert(#cachedHarborSupport==47) -- exact union: old39 + six physical ferry decks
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
ck(first.x==180 and first.z==58,"actual first starter cell")
-- Earn real tokens with no pet, then buy all four same-species copies.
path(A,{{-32,-162},{-32,-20},{-8,-20},{0,0}})
path(A,{{19,-5.7},{47,-5.7},{49,0},{61,0},{64,-5.7},{102,-5.7},{126,0},{180,0}})
collectCell(A,first,30,false)
bank(A,first,30,30)
path(A,{{180,0},{126,0},{102,-5.7},{64,-5.7},{61,0},{49,0},{47,-5.7},{19,-5.7},{0,0},{-8,-20},{-32,-20},{-32,-162},{0,-192},{106,-192},{106,-182}})
ck(state(A).tokens>=160,"all four earned hatches funded")
for _=1,4 do action(A,"Hatch","harbor");wait(1.3) end
local key,stack=next(state(A).inventory)
ck(stack and stack.species=="sproutling" and stack.variant=="slime" and stack.count==4,"real four Slime Rain common hatches")
action(A,"EquipSlots",{key,key,key,key})
local rates=state(A).passiveIntervals
ck(rates.Normal==10 and rates.Gold==5 and rates.Diamond==4 and rates.Prismatic==3,"server passive tier projection")
ck(state(A).eventMultiplier==250 and state(A).luckMultiplier==10 and state(A).speciesMultiplier==2.2,"preserved event/species modifiers")
local function pulses()
 local list={}
 for _,e in ipairs(effects) do ck(e[1]~="PassivePulse" and e[1]~="PassiveClock","no broadcast of private passive clocks") end
 for _,e in ipairs(events) do
  if e[1]=="PassivePulse" then ck(e.to==A.p.Name and e[2]==A.p,"owner-only passive delivery");table.insert(list,e[5])
  elseif e[1]=="PassiveClock" then ck(e.to==e[2].Name and e[5].passiveClock,"owner-only clock delivery") end
 end
 return list
end
path(A,{{106,-192},{0,-192},{-32,-162},{-32,-20},{-8,-20},{0,0}})
ck(flock(A)==0 and #pulses()==0,"no passive during safe hub crossing")
action(A,"EquipSlots",{})
walk(A,0,-21)
action(A,"EquipSlots",{key,key,key,key})
-- Stay motionless within ordinary pulse range, even after the timer becomes ready.
local n0=#pulses()
wait(10.2)
ck(#pulses()==n0,"no idle farming")
local before=state(A).creditedDucks;local tokens=state(A).tokens;local saved=A.p:GetAttribute("Saved")
walk(A,0,-23.5)
ck(#pulses()==n0+1 and pulses()[n0+1].slot==1 and pulses()[n0+1].interval==10,"first actual normal pulse")
ck(flock(A)==1 and state(A).creditedDucks==before and state(A).tokens==tokens and A.p:GetAttribute("Saved")==saved,"no credit or physical bank on pulse")
walk(A,0,0)
ck(state(A).creditedDucks==before+550 and state(A).tokens==tokens+8 and A.p:GetAttribute("Saved")==saved+1,"actual variant bank preserved")
for i,point in ipairs({{23,0},{0,23},{-23,0}}) do
 walk(A,point[1],point[2])
 ck(#pulses()==n0+1+i and pulses()[n0+1+i].slot==i+1,"separate equipped slot pulse "..(i+1))
 walk(A,0,0)
end
action(A,"EquipSlots",{key});action(A,"Fuse",key)
local fused
for k,row in pairs(state(A).inventory) do if row.tier=="Gold" then fused=k end end
ck(fused and state(A).inventory[fused].variant=="slime","real fusion keeps slime")
action(A,"EquipSlots",{fused})
local p0=#pulses()
walk(A,0,-21)
ck(#pulses()==p0,"fused slot not immediately ready")
wait(5.1);walk(A,0,-23.5)
ck(#pulses()==p0+1 and pulses()[p0+1].tier=="Gold" and pulses()[p0+1].interval==5,"real five-second Gold cooldown")
walk(A,0,0)
-- Current expanded same-cell accepted path. Pulse must not fire on bridge or at bank.
path(A,{{19,-5.7},{47,-5.7},{49,0},{61,0},{64,-5.7},{102,-5.7},{126,0},{180,0},{180,36}})
local beforeCell=#pulses();local cellWallet=state(A).creditedDucks
local target=L.starterSpots(first)[1]
ck(flock(A)==0,"no bridge pulse/physical pickup")
-- Move just outside ordinary contact/range of the closest site on actual support.
local dx=target.x-180;local dz=target.z-36
local distance=math.sqrt(dx*dx+dz*dz)
local aimX=target.x-dx/distance*7;local aimZ=target.z-dz/distance*7
walk(A,aimX,aimZ)
wait(5.1);local beforeMove=#pulses()
walk(A,aimX-dx/distance*.8,aimZ-dz/distance*.8)
if #pulses()==beforeMove then walk(A,aimX+dx/distance*.8,aimZ+dz/distance*.8) end
ck(#pulses()>beforeCell and flock(A)>0,"actual expanded same-cell passive")
ck(state(A).creditedDucks==cellWallet and B.p:GetAttribute("Saved")==0,"no early grants or peer contamination")
walk(A,180,58)
ck(flock(A)==0 and state(A).creditedDucks>cellWallet,"real expanded passive physical bank")
-- Forged pulse request has no public handler.
local banked=state(A).creditedDucks;action(A,"PassivePulse",Vector3.new(0,9,0));ck(state(A).creditedDucks==banked,"no public pulse endpoint")
-- Exercise an equipped traversal of the genuine pickup-free old bypass,
-- then current linked seam. Any optional new ferry rectangle is tested in union.
local pulseBeforeTravel=#pulses()
path(A,{{180,0},{126,0},{102,-5.7},{64,-5.7},{61,0},{49,0},{47,-5.7},{19,-5.7},{0,0}})
ck(flock(A)==0 and #pulses()==pulseBeforeTravel,"equipped old safe bypass remains empty")
-- Actual combined six-rectangle ferry, ready Gold pet still equipped.
-- Genuine proximity prompt and accepted supported path in both directions.
local ferryWallet,ferryTokens,ferrySaved=state(A).creditedDucks,state(A).tokens,A.p:GetAttribute("Saved")
for _,point in ipairs(L.FerryWaypoints) do
 walk(A,point.x,point.z)
 ck(flock(A)==0 and #pulses()==pulseBeforeTravel,"equipped new ferry walk stays pickup-free")
end
local geom=workspace.MapExpansionPreview
local function ferry(id)
 local prompt
 for _,obj in ipairs(geom[id]:GetDescendants()) do if obj:IsA("ProximityPrompt") then prompt=obj;break end end
 ck(prompt~=nil,"actual ferry prompt")
 context={player=A.p};prompt.Triggered:Fire(A.p);context=nil;wait(.8)
end
ferry("main1_ferry")
ck(server.cache.MapExpansionSession.zone(A.p)=="outer" and flock(A)==0,"actual equipped ferry outward")
walk(A,-22,M.Zones.outer.z);ferry("outer_ferry_back")
ck(server.cache.MapExpansionSession.zone(A.p)=="starter" and flock(A)==0 and #pulses()==pulseBeforeTravel,"actual equipped ferry return without passive")
ck(state(A).creditedDucks==ferryWallet and state(A).tokens==ferryTokens and A.p:GetAttribute("Saved")==ferrySaved,"equipped ferry no rewards")
walk(A,0,0)

path(A,{{-5.7,19},{-5.7,47},{0,49},{0,61},{-5.7,64},{-5.7,101},{0,108},{0,124},{0,150}})
ck(server.cache.MapExpansionSession.zone(A.p)=="outer" and flock(A)==0,"equipped linked crossing keeps empty flock")
path(A,{{0,245},{0,420},{175,420},{600,420}})
ck(flock(A)==0,"outer satellite bank arrives empty")
local outer=L.OuterCells[5]
ck(outer.x==600 and outer.z==420,"actual Outer satellite")
local zoneReset
for _,e in ipairs(events) do
 if e[1]=="PassiveClock" and e[5].passiveClock.zone=="outer" then
  ck(e[3]=="sproutling" and tyof(e[4])=="Vector3","valid effect envelope")
  zoneReset=e
 end
end
local remoteClock=zoneReset and zoneReset[5].passiveClock
ck(remoteClock and remoteClock.character==A.p.Character and remoteClock.slots[1].key==fused,"private reset in new zone")
ck(math.abs(remoteClock.slots[1].readyAt-(1000+zoneReset.t+5))<.01,"fresh Gold timer on new deck")
action(A,"EquipSlots",{})
local os=L.outerSpots(outer)[1]
walk(A,os.x+9,os.z)
-- Attach the actual client for the final equip, idle, pickup and bank. Round-trip
-- the server's descriptor array through the simulator's JSON fixture.
local snapshots,encode={},methods.JSONEncode
function methods.JSONEncode(service,rows)
 local encoded=encode(service,rows)
 snapshots[encoded]=rows
 return encoded
end
function methods.JSONDecode(_,encoded) return assert(snapshots[encoded]) end
local client=runScript("PetClient",petContext(A.p))
local gui=assert(A.p.PlayerGui:FindFirstChild("PetLookout"))
local strip
for _,o in ipairs(gui:GetDescendants()) do
 if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100) end
 if o.Name=="AutoRescue" then strip=o end
end
setSize(gui,844,390)
wait(1.3)
action(A,"EquipSlots",{fused})
ck(strip.Visible and strip.AutoSlot1.Status.Text=="5s" and strip.Hint.Text:find("Auto only"),"earned Gold appears on expedition HUD")
local remotePulse=#pulses();local remoteWallet=state(A).creditedDucks
wait(5.1)
ck(#pulses()==remotePulse and strip.AutoSlot1.Status.Text=="Ready","ready remote idle does not farm")
walk(A,os.x+6,os.z)
wait(.15)
ck(#pulses()==remotePulse+1 and flock(A)==1,"actual current remote same-cell passive")
ck(pulses()[remotePulse+1].passiveClock.zone=="outer","new zone timer")
ck(strip.AutoSlot1.Status.Text=="+1" and strip.Hint.Text=="Sproutling  +1 duck","actual server event confirmed on HUD")
ck(workspace.PetPresentation.Effects.Auto_sproutling.RescuePearl.Anchored,"earned follower art")
ck(state(A).creditedDucks==remoteWallet,"remote pulse cannot grant directly")
walk(A,600,420)
ck(flock(A)==0 and state(A).creditedDucks>remoteWallet and B.p:GetAttribute("Saved")==0,"real remote bank and peer isolation")
client.Destroying:Fire()
print("PASS exact current actual geometry, four normal slots/10s, no idle, Gold fusion5s, preserved 250x/10x, legacy/expanded/Outer indexed capture, equipped bypass, physical banks and peer")
