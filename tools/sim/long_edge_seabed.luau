-- Genuine authored Harbor support, ordinary movement and carried duck.
-- Reproduction is mock trajectory sampling, not native physics.
local function eq(got,expected,label) check(got==expected,label..": "..tostring(got).." != "..tostring(expected)) end
local function wait(n) for _=1,math.ceil(n*30) do step(1/30) end end
local A,B=once("A"),once("B")
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
wait(.8)
local Transit=server.cache.MapExpansionSession
local Evidence=server.cache.AcceptedMovementEvidence
local function event(b,key)
 local n=0;for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==key then n+=1 end end;return n
end
local function snap(b)
 local s=petState[b.p.Name]
 return {s.creditedDucks,s.tokens,b.p:GetAttribute("Saved"),b.p:GetAttribute("Score")}
end
local function same(b,s,label)
 local t=snap(b);for i=1,4 do eq(t[i],s[i],label.." "..i) end
end
local function count(b)
 local s=b.p:GetAttribute("Flock") or ""
 return if s=="" then 0 else select(2,s:gsub(",",""))+1
end
local function cast(x,z,y,dy)
 return methods.Raycast(workspace,Vector3.new(x,y,z),Vector3.new(0,dy,0),{FilterDescendantsInstances={haul}})
end
-- Old global and east/west recovery floors retained.
for _,q in ipairs({{119,80},{200,100},{-200,100},{200,-175},{-200,-175}}) do
 local hit=cast(q[1],q[2],4,-3)
 check(hit and math.abs(hit.Position.Y-1.6)<.02,"old seabed retained")
end
-- No change to dry topology at affected margins, on either coast.
for _,side in ipairs({-1,1}) do
 for _,q in ipairs({{200,-184},{250,-196},{265,-195},{265,-125}}) do
  local x,z=side*q[1],q[2]
  check(not M.onWalkable("starter",x,z) and not M.onFooting("starter",x,z) and not C.onBank(x,z)
     and #C.nearby(C.Spots,x,z,C.Radius)==0,"new margin is never dry, bank or capture")
 end
end
local function walk(b,x,z,feet,speed)
 feet=feet or 6;speed=speed or 18
 for _=1,5000 do
  local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
  if d<.06 then
   b.r.AssemblyLinearVelocity=Vector3.zero;wait(.1)
   local e=Evidence.read(b.p);check(e and e.supported and e.supportKind==(if feet==6 then "deck" else "water"),"actual supported position "..x..","..z)
   return
  end
  local go=math.min(d,speed/30)
  b.r.CFrame=CFrame.new(at.X+dx/d*go,feet+3,at.Z+dz/d*go)
  b.r.AssemblyLinearVelocity=Vector3.new(dx/d*speed,0,dz/d*speed);step(1/30)
 end
 error("actual walk did not finish "..x..","..z)
end
local cell=M.RescueCells.StarterCells[7]
local s=M.RescueCells.starterSpots(cell)[1]
check(cell.x==200 and cell.z==-100 and s.z>=-135 and s.x~=200,"actual current north pickup site")
walk(A,0,-173);walk(A,s.x,-164);walk(A,s.x,s.z)
check(count(A)>0,"actual genuine carried site")
walk(A,s.x,-164);walk(A,200,-164);walk(A,200,-181.4)
local n=count(A);local earned=snap(A);local peer=snap(B)
check(n>0 and Transit.zone(A.p)=="starter","real carry at long edge")
local splash,soak,leap=event(A,"Splash"),event(A,"Soak"),event(A,"Leap")
local bed=cast(200,-184.8,4,-3)
print("ACTUAL NORTH FLOOR",bed and bed.Instance.Name,bed and bed.Position.Y,"carry",n)
-- Move beyond the .75-foot ray margin continuously; sample ordinary gravity
-- at 30Hz, landing precisely at an actual authored water-floor hit.
for i=1,24 do
 local z=math.max(-184.8,-181.4-i*.6)
 local t=math.max(0,(i-3)/30)
 local feet=6-98.1*t*t
 local floor=cast(200,z,4,-3)
 if floor and feet<floor.Position.Y then feet=floor.Position.Y end
 A.r.CFrame=CFrame.new(200,feet+3,z)
 A.r.AssemblyLinearVelocity=Vector3.new(0,-196.2*t,if z>-184.8 then -18 else 0)
 step(1/30)
 if count(A)~=n or event(A,"Splash")~=splash then
  print("ACTUAL EDGE LOSS",A.r.Position.X,A.r.Position.Z,event(A,"Splash")-splash,"flock",count(A))
  same(A,earned,"old edge loss no rewards")
  same(B,peer,"peer isolated")
  check(false,"old northern floor gap loses actual carried site instead of ordinary water recovery")
 end
 local e=Evidence.read(A.p)
 if e and e.supported and e.supportKind=="water" then break end
end
local water=Evidence.read(A.p)
check(bed and bed.Instance.Name:find("VistaSeabed",1,true) and math.abs(bed.Position.Y-1.6)<.02,"actual new hidden seabed")
check(water and water.supported and water.supportKind=="water" and math.abs(water.feetY-1.6)<.15,"accepted water landing, not deck")
check(count(A)==n and A.h.Health<100 and A.h.Health>0 and event(A,"Soak")>soak,"ordinary soak retains flock initially")
same(A,earned,"no wet credits");same(B,peer,"peer isolated")
-- Wade back towards the edge, then a legal baseline jump onto original dry
-- deck. The water floor must not fabricate a deck or clearance receipt.
walk(A,200,-184.4,1.6,8)
local from=A.r.Position.Z
for i=1,24 do
 local t=i/30
 local z=from+i*.4
 local feet=1.6+58*t-98.1*t*t
 if t>58/196.2 and feet<=6 and M.onWalkable("starter",200,z) then feet=6 end
 A.r.CFrame=CFrame.new(200,feet+3,z)
 A.r.AssemblyLinearVelocity=Vector3.new(0,58-196.2*t,12)
 step(1/30)
 check(count(A)==n and event(A,"Splash")==splash,"actual water-to-deck recovery retained carry")
 local e=Evidence.read(A.p)
 if t>58/196.2 and e and e.supported and e.supportKind=="deck" then break end
end
local landed=Evidence.read(A.p)
check(landed and landed.supported and landed.supportKind=="deck","genuine dry return")
eq(event(A,"Leap"),leap,"water jump no wave receipt")
same(A,earned,"jump no rewards")
-- Bank only on genuine established nearby ring.
walk(A,200,-164);walk(A,200,-100)
eq(count(A),0,"real bank empties flock")
eq(petState.A.creditedDucks,earned[1]+n,"actual ordinary bank credit")
eq(petState.A.tokens,earned[2]+8*n,"actual ordinary bank tokens")
eq(A.p:GetAttribute("Saved"),earned[3]+n,"actual physical rescues once")
same(B,peer,"peer remains independent")
eq(Transit.zone(A.p),"starter","no portal skip")
-- The new band is water support only; still fenced by source envelope.
for _,side in ipairs({-1,1}) do
 for _,q in ipairs({{200,-184},{250,-196},{265,-195},{265,-125}}) do
  local x,z=side*q[1],q[2]
  local hit=cast(x,z,4,-3)
  check(M.starterEnvelope(x,z) and hit and math.abs(hit.Position.Y-1.6)<.02,"new band accepted water only")
 end
 check(not M.starterEnvelope(side*267,-195) and not M.starterEnvelope(side*250,-199),"unchanged finite outer water boundary")
end
-- Peer has no permission to teleport to this new water band.
B.r.CFrame=CFrame.new(265,4.6,-195);step(1/30);wait(.15)
check(not (math.abs(B.r.Position.X-265)<.1 and math.abs(B.r.Position.Z+195)<.1),"forged movement still reset")
same(B,peer,"forged margin no payout")
-- Genuine peer walk reaches the newly widened X/Z corner in water. This
-- is outside the old envelope on both axes, not only a static geometry check.
walk(B,-8,-20);walk(B,-32,-20);walk(B,-32,-162)
walk(B,0,-173);walk(B,249,-173);walk(B,249,-181.4)
local peerSplash=event(B,"Splash")
for i=1,24 do
 local x=249+i*.4
 local z=-181.4-i*.4
 local t=math.max(0,(i-3)/30)
 local feet=6-98.1*t*t
 local floor=cast(x,z,4,-3)
 if floor and feet<floor.Position.Y then feet=floor.Position.Y end
 B.r.CFrame=CFrame.new(x,feet+3,z)
 B.r.AssemblyLinearVelocity=Vector3.new(12,-196.2*t,-12)
 step(1/30)
 check(event(B,"Splash")==peerSplash,"genuine corner descent")
 local e=Evidence.read(B.p)
 if e and e.supported and e.supportKind=="water" then break end
end
local e=Evidence.read(B.p)
check(e and e.supported and e.supportKind=="water","genuine corner landing")
walk(B,265,-195,1.6,12)
e=Evidence.read(B.p)
check(e and e.supportKind=="water" and e.x>260 and e.z< -190,"actual newly widened corner accepted water")
same(B,peer,"new edge wading no reward")
eq(count(B),0,"new region cannot add pickup")
-- Cross the true finite fence continuously (not a client warp); old bounds
-- beyond the added margin still trigger the ordinary no-reward reset.
for i=1,10 do
 B.r.CFrame=CFrame.new(265,4.6,-195-i*.4)
 B.r.AssemblyLinearVelocity=Vector3.new(0,0,-12)
 step(1/30)
 if event(B,"Splash")>peerSplash then break end
end
eq(event(B,"Splash"),peerSplash+1,"actual edge fence reset")
eq(Transit.zone(B.p),"starter","new margin no alternate zone")
same(B,peer,"finite fence no payout")

print("PASS actual long-edge fall water landing/soak, legal return and exact bank; both coasts water only, old floors unchanged, no wave/portal reward or peer warp")
