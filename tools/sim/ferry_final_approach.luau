local A,B=once("A"),once("B")
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.8)
local E=server.cache.AcceptedMovementEvidence
local Transit=server.cache.MapExpansionSession
local function walk(b,x,z)
 for _=1,4500 do
  local at=b.r.Position; local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
  if d<.06 then b.r.AssemblyLinearVelocity=Vector3.zero;wait(.1);local e=E.read(b.p);check(e and e.supported and e.supportKind=="deck","actual dry path");return end
  local go=math.min(d,18/30);b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go);b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18);step(1/30)
 end
 error("walk failed")
end
local function path(b,p) for _,q in ipairs(p) do walk(b,q[1],q[2]) end end
local function floor(x,z)
 local hit=methods.Raycast(workspace,Vector3.new(x,10,z),Vector3.new(0,-8,0),{FilterDescendantsInstances={haul}})
 return hit and hit.Position.Y
end
local x,z=11.5,104.5
local nearest=math.huge
for i,s in ipairs(C.Spots) do if i~=18 then nearest=math.min(nearest,math.sqrt((s.x-x)^2+(s.z-z)^2)) end end
for i=0,15 do local a=i*math.pi/8;local px,pz=x+1.25*math.cos(a),z+1.25*math.sin(a);check(M.onWalkable("starter",px,pz) and math.abs(floor(px,pz)-6)<.02,"actual candidate deck footprint") end
check(nearest>2*C.Radius,"candidate separation")
-- Sample both natural straight segments without any waypoint, using the
-- exact generated collision and center walk policy at 0.2 studs.
local function segment(ax,az,bx,bz)
 local n=math.ceil(math.sqrt((bx-ax)^2+(bz-az)^2)*5)
 for i=0,n do
  local px,pz=ax+(bx-ax)*i/n,az+(bz-az)*i/n
  check(M.onWalkable("starter",px,pz) and math.abs(floor(px,pz)-6)<.02,"natural route crosses unsupported corner")
 end
end
segment(0,73,x,z);segment(x,z,0,0)
check(x-5.7>C.Radius,"both lateral route capture clearance")

print("CANDIDATE",x,z,"nearest other",nearest,"actual floor",floor(x,z),"gate distance",math.sqrt((x+5)^2+(z-101)^2))
local function calm(seconds)
 for _=1,1800 do local wave,eta=C.wave(workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch"),3);if not wave and eta>=(seconds or 9) then return end;step(1/30) end
 error("no calm")
end

local function stat(b)
 local s=petState[b.p.Name]
 return {s.tokens,s.creditedDucks,b.p:GetAttribute("Saved")}
end
local function unchanged(b,old)
 local now=stat(b);for i=1,3 do check(now[i]==old[i],"no transit payout") end
end
local function held(b) return b.p:GetAttribute("Flock") end
local function pickup(b) return b.p:GetAttribute("Taken"):sub(18,18) end
local function enter(b,id)
 local gate=workspace.MapExpansionPreview[id]
 context={player=b.p};gate["Server transit prompt anchor"].VerifiedTransit.Triggered:Fire(b.p);context=nil;wait(.8)
end
local function initial(b) path(b,{{-32,-162},{-32,-20},{-8,-20},{0,0}}) end
local toBeach={{-5.7,19},{-5.7,47},{0,49},{0,61},{-5.7,64},{-5.7,88}}
local home={{0,104.5},{-5.7,88},{-5.7,64},{0,61},{0,49},{-5.7,47},{-5.7,19},{0,0}}
initial(A);initial(B)
calm();path(A,toBeach)
check(held(A)=="","genuine empty west final approach")
walk(A,0,95)
check(held(A)=="" and pickup(A)=="0","old site18 point no longer catches empty traveler")
walk(A,-5,101)
local a0,b0=stat(A),stat(B)
enter(A,"main1_ferry")
check(Transit.zone(A.p)=="outer" and held(A)=="","actual empty ferry succeeds")
unchanged(A,a0);unchanged(B,b0)
walk(A,-22,M.Zones.outer.z);enter(A,"outer_ferry_back")
check(Transit.zone(A.p)=="starter" and held(A)=="","actual free ferry return")
unchanged(A,a0)
-- The symmetrical earlier side route also stays pickup-free.
calm()
path(B,{{5.7,19},{5.7,47},{0,49},{0,61},{5.7,64},{5.7,88},{0,95}})
check(held(B)=="" and pickup(B)=="0","east lateral route remains empty")
walk(B,-5,101);enter(B,"main1_ferry")
check(Transit.zone(B.p)=="outer" and held(B)=="","empty east ferry succeeds")
unchanged(B,b0)
walk(B,-22,M.Zones.outer.z);enter(B,"outer_ferry_back")
check(Transit.zone(B.p)=="starter" and held(B)=="","east free return")
unchanged(B,b0)
-- Complete prompt disk versus contact disk, not just one walking line.
local spot=C.Spots[18]
check(spot.lane==3 and spot.kind==8 and spot.x==11.5 and spot.z==104.5 and #C.Spots==423,"exact stable site18")
local T=require("./MapTransitRules")
check(math.sqrt((spot.x+5)^2+(spot.z-101)^2)>T.MaxGateDistance+C.Radius,"entire circular gate area separated from pickup")
-- Preserve genuine per-player collection: both can deliberately acquire the
-- same stable ID, but neither can duplicate its own held duck or bank twice.

local function both(x,z)
 for _=1,4500 do
  local done=true
  for _,b in ipairs({A,B}) do
   local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
   if d>=.06 then
    done=false;local go=math.min(d,18/30)
    b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
    b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
   else b.r.AssemblyLinearVelocity=Vector3.zero end
  end
  step(1/30)
  if done then return end
 end
 error("both actual walks failed")
end
calm(12.8)
for _,q in ipairs(toBeach) do both(q[1],q[2]) end
both(0,104.5)
check(held(A)=="" and held(B)=="","no hidden auto capture")
both(11.5,104.5)
check(pickup(A)=="2" and pickup(B)=="2" and held(A)~="" and held(B)~="","separate private same-site pickups")
local fa,fb=held(A),held(B);wait(.15)
check(held(A)==fa and held(B)==fb,"private held duplicate denied")
unchanged(A,a0);unchanged(B,b0)
for i=1,#home-1 do both(home[i][1],home[i][2]) end
local function bank(b,old)
 walk(b,0,0)
 check(held(b)=="" and pickup(b)=="1","normal bank starts private cooldown")
 local now=stat(b)
 check(now[1]==old[1]+8 and now[2]==old[2]+1 and now[3]==old[3]+1,"exact one physical/token/credit bank")
 wait(.3);unchanged(b,now)
end
bank(A,a0);check(pickup(B)=="2","peer held unaffected by other bank")
bank(B,b0)
print("PASS old both lateral final routes empty, genuine ferry return, exact stable site18 deliberate peer captures and ordinary single banks")
