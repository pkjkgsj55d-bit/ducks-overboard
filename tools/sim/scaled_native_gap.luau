-- Actual generated map, scaled native R15 root/hip, logged late packet shapes.
-- Seed1/2: dry deck -> real center water gap at high apex, natural return.
-- Seed3: real side deck -> gap -> dock, exact observed final native samples.
-- Seed4: true water-origin high arc cannot borrow dry calibration.
-- Seed5: malicious horizontal warp during gap flight; seed6 real solid crest.
-- Seed7: actual c78 native rejection at24.378,-11.848, exact recorded final samples.
local A,B=once("Scaled"),once("Peer")
workspace.Gravity=196.2
raw[A.h].p.MaxHealth=100;raw[B.h].p.MaxHealth=100
local offset=.9+2.289
A.r.Size=Vector3.new(1.4,1.8,.85);A.h.HipHeight=2.289
local function wait(s)for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local M=server.cache.MapExpansionPolicy
local E=server.cache.AcceptedMovementEvidence
local J=server.cache.JumpProgressionService
local Obby=server.cache.SecretObbySession
local g=workspace.MapExpansionPreview
local all={workspace.Harbor,g.StarterLink}
local function floorAt(x,z)
 local h=methods.Raycast(workspace,Vector3.new(x,30,z),Vector3.new(0,-35,0),{FilterDescendantsInstances=all})
 return h and h.Position.Y
end
local function stats(P)return{P.p:GetAttribute("Flock"),P.p:GetAttribute("Saved"),P.p:GetAttribute("Score"),petState[P.p.Name].creditedDucks,petState[P.p.Name].tokens,P.h.Health}end
local function same(a,b,why,lo,hi)for k=lo or 1,hi or 6 do check(a[k]==b[k],why.." "..k) end end
local function put(x,z,fy,vy,dt)
 local old=A.r.Position
 A.r.CFrame=CFrame.new(x,fy+offset,z)
 A.r.AssemblyLinearVelocity=Vector3.new((x-old.X)/dt,vy,(z-old.Z)/dt)
 step(dt)
 return (A.r.Position-Vector3.new(x,fy+offset,z)).Magnitude<.1
end
local function walk(x,z)
 for _=1,5000 do
  local at=A.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx^2+dz^2)
  if d<.01 then A.r.AssemblyLinearVelocity=Vector3.zero;wait(.15);return end
  local go=math.min(d,16/30);local nx,nz=at.X+dx/d*go,at.Z+dz/d*go
  check(floorAt(nx,nz)==6,"genuine scaled walking deck")
  check(put(nx,nz,6,0,1/30),"scaled walk reset")
 end
 error("walk")
end
walk(-32,-192);walk(-32,-162);walk(-32,-20);walk(-8,-20);walk(0,0)
local function calm(lane,need)
 for _=1,2400 do
  local w,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),lane)
  if not w and eta>=need then return end
  step(1/30)
 end
 error("calm")
end
local case=if SEED==5 or SEED==6 then 1 else SEED
local peer,peerPos=stats(B),B.r.Position
if case==4 then
 for _=1,2400 do
  local t=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
  local a,eta=C.wave(t,1);local b,eta2=C.wave(t,2)
  if not a and not b and eta>=4 and eta2>=4 then break end
  step(1/30)
 end
 walk(16.8,-16.8)
 check(E.read(A.p) and E.read(A.p).supportKind=="deck","actual dry rim")
 for i=1,15 do
  local t=i/30
  local q=math.min(1,t/.45)
  local fy=math.max(1.6,6-98.1*t*t)
  check(put(16.8+2.8*q,-16.8-2.8*q,fy,-196.2*t,1/30),"genuine fall to water")
 end
 wait(.18)
 check(floorAt(19.6,-19.6)==1.6 and E.read(A.p) and E.read(A.p).supportKind=="water","actual water-origin support")
 local before=stats(A)
 for i=1,15 do
  local t=i*.049
  local fy=1.6+71*t-98.1*t*t
  if not put(19.6,-19.6,fy,71-196.2*t,.049) then
   check(math.abs(A.r.Position.X)<.1 and math.abs(A.r.Position.Z)<.1,"water-origin invalid arc fails closed")
   same(stats(A),before,"no water-origin progression",2,5)
   same(stats(B),peer,"peer");print("PASS SCALED WATER ORIGIN DENIED");return
  end
 end
 error("water-origin borrowed dry calibration")
end
local seq,land,lane
if case==1 then
 calm(3,4)
 walk(12.7,14.4)
 seq={{.049,12.5,15.35,9.25,62},{.049,12.3,16.3,12.1,52},{.049,12.1,17.25,14.4,42},
 {.071,11.8,18.7,16.7,30},{.049,11.527,19.709,17.633,24},{.049,11.349,20.636,18.323,12},
 {.049,11.192,21.493,18.596,3.232}}
 land={11.5,19.0};lane=3
elseif case==2 then
 walk(-8,-20);walk(-32,-20);walk(-25,-25)
 calm(1,3)
 seq={{.049,-24.5,-25.8,9.1,61},{.050,-24.0,-26.65,11.9,50},{.050,-23.6,-27.55,13.9,40},
 {.034,-23.1,-28.75,14.6,30},{.050,-22.627,-30.073,15.272,27},{.050,-22.262,-30.753,16.333,20},
 {.050,-21.779,-31.634,17.294,14.527}}
 land={-23,-29.8};lane=1
elseif case==7 then
 calm(2,4);walk(19.8,-10.8)
 check(put(19.8,-10.8,5.739,0,.05),"actual native low supported launch")
 A.r.AssemblyLinearVelocity=Vector3.zero;wait(.12)
 seq={{.050,20.8,-11.0,8.5,62},{.050,21.55,-11.25,10.5,52},
 {.035,22.431,-11.459,11.929,47},{.048,23.366,-11.641,14.331,43},{.048,24.378,-11.848,16.469,37.809}}
 land={20,-10.8};lane=2
else
 calm(2,8);walk(45.5,0);walk(45.5,-10.2)
 calm(2,3)
 seq={{.050,44.65,-9.95,9.3,62},{.035,43.6,-9.55,11.4,53},{.050,42.410,-8.287,13.169,45},
 {.049,41.437,-7.843,15.386,35},{.049,40.882,-7.394,16.564,27.061}}
 land={38,-6};lane=2
end
if SEED==6 then
 for _=1,2400 do
  local w=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),3)
  if w and w>=31 and w<=31.5 then break end
  step(1/30)
 end
end
local start=A.r.Position
check(floorAt(start.X,start.Z)==6 and E.read(A.p) and E.read(A.p).supportKind=="deck","genuine scaled deck launch")
check(J.snapshot(A.p).power==58 and A.h.JumpPower==58,"baseline entitlement")
local before=stats(A)
local crossed=false
for _,q in ipairs(seq) do
 local floor=floorAt(q[2],q[3])
 if floor~=6 then crossed=true end
 check(put(q[2],q[3],q[4],q[5],q[1]),"scaled native-shaped airborne arc reset")
 if crossed then
  check(E.read(A.p)==nil and not Obby.canEnter(A.p),"gap motion must not grant evidence or gate")
  same(stats(A),before,"gap motion no progression")
 end
 check(J.snapshot(A.p).power==58 and J.snapshot(A.p).flightActive,"calibration changed entitlement")
end
check(crossed,"actual projected center crossed real water gap")
if SEED==5 then
 local q=seq[#seq]
 check(not put(q[2]+40,q[3],q[4],0,.05),"gross horizontal warp survived gap")
 check(math.abs(A.r.Position.X)<.1 and math.abs(A.r.Position.Z)<.1,"warp fail closed")
 same(stats(A),before,"no warp progression",2,5);same(stats(B),peer,"peer")
 print("PASS SCALED GAP WARP DENIED");return
end
local last=seq[#seq];local x0,z0,fy0,v0=last[2],last[3],last[4],last[5]
local waveBefore=0
for _,e in ipairs(events) do if e.to==A.p.Name and e[1]=="Wave" then waveBefore+=1 end end
for i=1,20 do
 local t=i*.049
 local fy=math.max(6,fy0+v0*t-98.1*t*t)
 local u=math.min(1,t/.22)
 local x,z=x0+(land[1]-x0)*u,z0+(land[2]-z0)*u
 if SEED==6 then x,z=x0,z0 end
 local ok=put(x,z,fy,v0-196.2*t,.049)
 if SEED==6 and not ok then
  local n=0;for _,e in ipairs(events) do if e.to==A.p.Name and e[1]=="Wave" then n+=1 end end
  check(n==waveBefore+1,"actual gap wave contact, not a shape reset")
  same(stats(A),before,"no true wave reward",2,5);same(stats(B),peer,"peer")
  print("PASS SCALED GAP ACTUAL WAVE");return
 end
 check(ok,"scaled natural gap landing reset")
 if fy>6 then
  check(E.read(A.p)==nil and not Obby.canEnter(A.p),"no airborne gap support proof")
  same(stats(A),before,"no airborne gap progression")
 else break end
end
check(SEED~=6,"actual gap wave never hit")
check(floorAt(land[1],land[2])==6,"actual physical landing deck")
A.r.AssemblyLinearVelocity=Vector3.zero;wait(.18)
check(E.read(A.p) and E.read(A.p).supportKind=="deck" and not J.snapshot(A.p).flightActive,"fresh real landing restores evidence")
same(stats(A),before,"no synthetic landing progression",2,5)
same(stats(B),peer,"peer unchanged");check((B.r.Position-peerPos).Magnitude<.1,"peer moved")
print("PASS SCALED NATIVE GAP",case)