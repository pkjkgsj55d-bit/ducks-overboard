-- Genuine Outer satellite banks and earned full120 after Cloudtop retires Starter fields.
-- Existing actual geometry/Dock/MapTransit setup; no profile, token, position teleport,
-- collision support, event/wave schedule, or accepted evidence injection.
local A,B=once("A"),once("Peer")
local L=M.RescueCells
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local E=server.cache.AcceptedMovementEvidence
local Transit=server.cache.MapExpansionSession
local O=server.cache.OuterRescueRoute or require("./OuterRescueRoute")
local P=server.cache.PetCatalog
local K=server.cache.CarryCapacity
local geometry=workspace.MapExpansionPreview
local function state(b) return assert(petState[b.p.Name]) end
local function count(b) local n=0;for _ in (b.p:GetAttribute("Flock") or ""):gmatch("[^,]+") do n+=1 end;return n end
local function held(b)
 local ids={};local bits=b.p:GetAttribute("OuterTaken")
 for i=1,#O.Spots do if bits:sub(i,i)=="2" then ids[i]=true end end
 return ids
end
local function number(ids) local n=0;for _ in pairs(ids) do n+=1 end;return n end
local function event(b,name) local n=0;for _,q in ipairs(events) do if q.to==b.p.Name and q[1]==name then n+=1 end end;return n end
local function action(b,...) context={player=b.p};Rep.Dock.PetAction:FireServer(...);context=nil;wait(.2) end
local function prompt(id) for _,q in ipairs(geometry[id]:GetDescendants()) do if q:IsA("ProximityPrompt") then return q end end end
local function trigger(b,pr) context={player=b.p};pr.Triggered:Fire(b.p);context=nil;wait(.8) end
local function walk(b,x,z)
 for _=1,6500 do
  local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
  if d<.06 then
   b.r.AssemblyLinearVelocity=Vector3.zero;wait(.1)
   local e=E.read(b.p)
   check(e and e.supported and e.supportKind=="deck","actual accepted dry endpoint "..x..","..z)
   return
  end
  local go=math.min(d,18/30);local nx,nz=at.X+dx/d*go,at.Z+dz/d*go
  b.r.CFrame=CFrame.new(nx,9,nz);b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
  step(1/30)
  check(math.abs(b.r.Position.X-nx)<.2 and math.abs(b.r.Position.Z-nz)<.2,"unexpected reset/walk correction")
 end
 error("actual walk failed "..x..","..z)
end
local function path(b,points) for _,q in ipairs(points) do walk(b,q[1],q[2]) end end
local function snapshot(b)
 return {b.p:GetAttribute("Saved"),b.p:GetAttribute("Score"),state(b).tokens,state(b).creditedDucks,state(b).lifetimeCreditedDucks,state(b).carryLevel,b.p:GetAttribute("CarryLimit"),event(b,"Home"),b.p:GetAttribute("Flock")}
end
local peer=snapshot(B)
local function peerSame()
 local now=snapshot(B);for i,v in ipairs(peer) do check(now[i]==v,"peer isolated field "..i) end
 check(Transit.zone(B.p)=="starter","peer zone unchanged")
end
check(A.p:GetAttribute("FirstRescueZone")=="outer" and B.p:GetAttribute("CarryLimit")==30,"actual Cloudtop route and base")
-- Deterministic genuine catalog roll, same as existing earned full120 test.
path(A,{{106,-192},{106,-182}})
local initial=state(A).tokens;math.randomseed(55);action(A,"Hatch","harbor");wait(1.3)
check(state(A).tokens==initial-P.Eggs[1].cost and state(A).owned.oracle==1,"real Oracle hatch at actual paid station")
action(A,"Equip","oracle")
check(state(A).speciesMultiplier==10000 and state(A).eventMultiplier==1,"real equipped normal multiplier")
path(A,{{106,-192},{0,-192},{M.Ferry.PlazaX,M.Ferry.PlazaZ}})
trigger(A,prompt(M.Ferry.PlazaGateId))
check(Transit.zone(A.p)=="outer" and count(A)==0 and event(A,"Home")==0,"genuine free plaza ferry without reward")
peerSame()
print("OUTER_FULL120: actual ferry/Oracle ready")
local function bank(b,cell,physical,credit)
 local before=snapshot(b);local ids=held(b)
 check(count(b)==physical and number(ids)==physical,"real distinct physical receipts before bank")
 check(not O.home(b.r.Position.X,b.r.Position.Z),"not already inside bank")
 walk(b,cell.x,cell.z)
 local after=snapshot(b)
 check(Transit.zone(b.p)=="outer" and count(b)==0 and after[1]==before[1]+physical and after[8]==before[8]+1,"exact one actual satellite bank")
 check(after[3]==before[3]+physical*P.RescueTokens and after[4]==before[4]+credit and after[5]==before[5]+credit,"exact physical/token/credit bank separation")
 local bits=b.p:GetAttribute("OuterTaken")
 for i in pairs(ids) do check(bits:sub(i,i)=="1","real committed site cooldown "..i) end
 local last
 for i=#events,1,-1 do local q=events[i];if q.to==b.p.Name and q[1]=="Home" then last=q;break end end
 check(last and last[2]==physical and type(last[3])=="number" and last[3]>0,"exact actual Home packet")
 wait(.3);local later=snapshot(b);for i,v in ipairs(after) do check(later[i]==v,"no repeated bank "..i) end
 peerSame();print("OUTER_FULL120 BANK",cell.id,physical,credit,after[1])
end
-- Every path stays in an actual generated disk, but avoid the bank's radius
-- whenever carrying. A direct chord may cross the center; use a radial rim arc.
local function chordClear(cell,ax,az,bx,bz)
 local dx,dz=bx-ax,bz-az;local den=dx*dx+dz*dz
 local k=if den==0 then 0 else math.clamp(((cell.x-ax)*dx+(cell.z-az)*dz)/den,0,1)
 return (ax+dx*k-cell.x)^2+(az+dz*k-cell.z)^2>22^2
end
local function around(b,cell,x,z)
 local a=b.r.Position
 if count(b)==0 or chordClear(cell,a.X,a.Z,x,z) then walk(b,x,z);return end
 local a0=math.atan2(a.Z-cell.z,a.X-cell.x);local a1=math.atan2(z-cell.z,x-cell.x)
 local diff=(a1-a0+math.pi)%(2*math.pi)-math.pi
 local n=math.max(1,math.ceil(math.abs(diff)/(math.pi/4)))
 for i=0,n do local ang=a0+diff*i/n;walk(b,cell.x+145*math.cos(ang),cell.z+145*math.sin(ang)) end
 walk(b,x,z)
end
local function collect(b,cell,target)
 local ids={}
 for i,s in ipairs(O.Spots) do if s.cell==cell.id then table.insert(ids,i) end end
 check(#ids==31,"real satellite site list")
 while count(b)<target do
  local bits=b.p:GetAttribute("OuterTaken");local at=b.r.Position;local best,dist
  for _,id in ipairs(ids) do
   if bits:sub(id,id)=="0" then local s=O.Spots[id];local d=(s.x-at.X)^2+(s.z-at.Z)^2
    if not dist or d<dist then best,dist=id,d end
   end
  end
  check(best~=nil,"not enough real waiting sites "..cell.id)
  local s=O.Spots[best];around(b,cell,s.x,s.z)
  check(b.p:GetAttribute("OuterTaken"):sub(best,best)=="2","actual physical pickup at site "..best)
 end
 check(count(b)==target,"exact carry target")
end
local cells=L.OuterCells
-- Real west island / bridge, no south wave route. Any incidental legacy pickups
-- are included in first physical bank; no artificial capture or reward.
path(A,{{-160,420},{-250,420},{-440,420}})
for round=1,4 do
 local cell=cells[1]
 collect(A,cell,30)
 bank(A,cell,30,300000)
 wait(8)
end
check(state(A).creditedDucks==1200000 and state(A).lifetimeCreditedDucks==1200000,"actual Oracle earned 1.2M")
local base=snapshot(A);local spent=0
for level=0,49 do
 local cost=K.cost(level);local before=state(A).creditedDucks
 action(A,"CarryUpgrade",level);spent+=cost
 check(state(A).carryLevel==level+1 and A.p:GetAttribute("CarryLimit")==K.capacity(level+1),"actual earned level/"..level)
 check(state(A).creditedDucks==before-cost and state(A).lifetimeCreditedDucks==base[5] and state(A).tokens==base[3] and A.p:GetAttribute("Saved")==base[1] and A.p:GetAttribute("Score")==base[2],"only wallet spent")
 if level%10==0 then action(A,"CarryUpgrade",level);check(state(A).carryLevel==level+1 and state(A).creditedDucks==before-cost,"stale funded quote denied") end
 peerSame()
end
check(spent==1043750 and state(A).creditedDucks==156250 and A.p:GetAttribute("CarryLimit")==120 and not state(A).carryUpgradeAvailable,"exact all50")
action(A,"CarryUpgrade",50);action(A,"CarryUpgrade",49)
check(state(A).creditedDucks==156250,"cap/stale quote no debit")
action(A,"Equip","")
check(A.p:GetAttribute("CarryLimit")==120 and state(A).speciesMultiplier==1,"unequip retains earned capacity")
print("OUTER_FULL120: all50 genuine")
-- All 120 held IDs from four far connected satellites, with no intermediate bank.
for i=1,4 do
 local cell=cells[i]
 if i>1 then
  local prev=cells[i-1]
  around(A,prev,prev.x,prev.z+160)
  walk(A,cell.x,cell.z-160)
 end
 collect(A,cell,math.min(i*31,120))
 local ids=held(A);local byCell=0
 for id in pairs(ids) do if O.Spots[id].cell==cell.id then byCell+=1 end end
 check(byCell==(if i==4 then 27 else 31) and number(ids)==count(A),"exact distinct satellite held IDs")
 check(A.p:GetAttribute("Saved")==base[1] and event(A,"Home")==base[8],"no interim bank")
 print("OUTER_FULL120 held",i,count(A))
end
local last=cells[4];local ids=held(A)
check(number(ids)==120 and count(A)==120,"exact unique full120")
local candidate
for i,s in ipairs(O.Spots) do if s.cell==last.id and A.p:GetAttribute("OuterTaken"):sub(i,i)=="0" then candidate=i;break end end
check(candidate~=nil,"real unclaimed 121st")
local s=O.Spots[candidate];around(A,last,s.x,s.z)
check(count(A)==120 and A.p:GetAttribute("OuterTaken"):sub(candidate,candidate)=="0","actual 121st contact denied")
check(number(held(A))==120 and event(A,"Home")==base[8],"121 denial no bank/reward")
bank(A,last,120,120)
check(state(A).creditedDucks==156370 and state(A).lifetimeCreditedDucks==1200120 and A.p:GetAttribute("Saved")==240,"exact final far bank")
peerSame()
print("PASS Outer Cloudtop full120, real 50 upgrades, cap121 denial, far satellite exact bank + peer isolation")
