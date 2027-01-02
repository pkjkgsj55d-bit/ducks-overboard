-- Actual generated GrandSpawn geometry and real Dock/Evidence/Jump.
-- Native repro: published R15 feet 6.01001, zero velocity, same XY at
-- next 5.79943s server heartbeat. No simulated support or seeded rewards.
local E=server.cache.AcceptedMovementEvidence
local J=server.cache.JumpProgressionService
local offset=3.25
local x,z,fy=-1.076846,-194.833191,6.01001
local function wait(n) for _=1,n do step(1/30) end end
local function at(r,a,b) return math.abs(r.Position.X-a)<.01 and math.abs(r.Position.Z-b)<.01 end
local function start(n,a,b,y)
 local p,r,h=addPlayer(n,844,390,2)
 r.Size=Vector3.new(1.4,1.8,.85);h.HipHeight=offset-.9
 r.CFrame=CFrame.new(a,(y or fy)+offset,b)
 r.AssemblyLinearVelocity=Vector3.zero;r.AssemblyAngularVelocity=Vector3.zero
 Players.PlayerAdded:Fire(p);wait(12)
 local e=E.read(p)
 check(e and e.supported and e.supportKind=="deck" and at(r,a,b),"initial actual accepted support "..n)
 return {p=p,r=r,h=h,e=e}
end
local function noGrant(v,reason)
 check(E.read(v.p)==nil,reason.." published proof")
 check(not J.snapshot(v.p).flightActive,reason.." granted flight")
 check((v.p:GetAttribute("Flock") or "")=="" and v.p:GetAttribute("Saved")==0
   and v.p:GetAttribute("Score")==0 and petState[v.p.Name].tokens==40,reason.." gave reward")
end
local function fresh(v,old)
 wait(4)
 local e=E.read(v.p)
 check(e and e.supported and e.supportKind=="deck" and at(v.r,x,z),"normal fresh supported evidence")
 check(not E.continues(old,e),"stale published segment bridged hitch")
end
for i,gap in ipairs({1.55,1.96,4,5.79943}) do
 local v=start("Measured"..i,x,z)
 step(gap)
 check(at(v.r,x,z),"stationary server freeze relocated spawn "..gap)
 noGrant(v,"discard "..gap);fresh(v,v.e)
end
local v=start("Repeated",x,z)
step(5.79943)
check(at(v.r,x,z),"first freeze relocated");noGrant(v,"first")
step(1.96)
check(at(v.r,x,z),"second stationary freeze relocated");noGrant(v,"second")
fresh(v,v.e)
v.e=E.read(v.p);step(1.55);noGrant(v,"fresh then freeze");fresh(v,v.e)
print("PASS exact measured stationary 5.79943s and 1.55/1.96/4, consecutive bounded discard, independent evidence and zero reward/flight")
local function denied(n,mutate,gap,advance)
 local d=start(n,x,z)
 if mutate then mutate(d) end
 if advance then clock+=advance end
 step(gap or 5.79943)
 check(at(d.r,0,0),"invalid hitch not denied: "..n)
 noGrant(d,"invalid "..n)
 return d
end
denied("Moved",function(d)d.r.CFrame=CFrame.new(x+.5,fy+offset,z);d.r.AssemblyLinearVelocity=Vector3.new(3,0,0)end)
denied("Velocity",function(d)d.r.AssemblyLinearVelocity=Vector3.new(.2,0,0)end)
denied("Angular",function(d)d.r.AssemblyAngularVelocity=Vector3.new(0,.2,0)end)
denied("Air",function(d)d.r.CFrame=CFrame.new(x,fy+offset+2,z)end)
denied("Unmatched",nil,1/30,5.79943)
denied("Oversize",nil,6.5)
local disabled={}
denied("NoActualSupport",function(d)
 local p=d.r.Position
 while true do
  local hit=methods.Raycast(workspace,p,Vector3.new(0,-4.2,0),{FilterDescendantsInstances={workspace.Harbor}})
  if not hit then break end
  disabled[#disabled+1]=hit.Instance;hit.Instance.CanQuery=false
 end
 check(#disabled>0,"actual generated center support found and withheld")
end)
for _,p in ipairs(disabled) do p.CanQuery=true end
local three=start("Third",x,z);step(1.55);noGrant(three,"first")
step(1.96);noGrant(three,"second")
step(1.96);check(at(three.r,0,0),"third stale interval not denied");noGrant(three,"third")
print("PASS moving, velocity, angular, air, mismatched elapsed, missing actual floor, oversized and third consecutive gap rejected")
-- A real new character on the same spot must stand on its own actual support
-- and cannot continue the old evidence's generation.
local body=start("Body",x,z);local old=body.p.Character
local m=make("Model");m.Name="Respawn";m.Parent=workspace
local rr=make("Part");rr.Name="HumanoidRootPart";rr.Size=Vector3.new(1.4,1.8,.85);rr.CFrame=CFrame.new(x,fy+offset,z);rr.Parent=m
rr.AssemblyLinearVelocity=Vector3.zero;rr.AssemblyAngularVelocity=Vector3.zero
local hh=make("Humanoid");hh.Name="Humanoid";raw[hh].p.Health=100;raw[hh].p.MaxHealth=100;raw[hh].p.HipHeight=offset-.9
raw[hh].p.RigType=Enum.HumanoidRigType.R15;raw[hh].p.FloorMaterial=Enum.Material.Air;hh.Parent=m
raw[body.p].p.Character=m;body.p.CharacterAdded:Fire(m);old:Destroy()
step(5.79943);wait(4)
local em=E.read(body.p)
check(em and em.characterIdentity==m and not E.continues(body.e,em),"new body stale anchor")
-- Ordinary accepted walk to an exposed legacy deck. Long server hitch
-- does not exempt that deck (even with unchanged XY and zero velocity).
local q=start("Exposed",x,z)
local function walk(a,b)
 for _=1,1500 do
  local pos=q.r.Position;local dx,dz=a-pos.X,b-pos.Z;local d=math.sqrt(dx^2+dz^2)
  if d<.03 then q.r.AssemblyLinearVelocity=Vector3.zero;wait(3);return end
  local go=math.min(d,15/30)
  q.r.CFrame=CFrame.new(pos.X+dx/d*go,6+offset,pos.Z+dz/d*go)
  q.r.AssemblyLinearVelocity=Vector3.new(dx/d*go*30,0,dz/d*go*30)
  step(1/30)
 end
 error("walk")
end
walk(-32,-192);walk(-32,-162);walk(-32,-20);walk(-8,-20);walk(0,0)
for _=1,2400 do
 local w,eta=C.wave(clock,3);if not w and eta>=3 then break end;step(1/30)
end
walk(0,36)
check(E.read(q.p) and E.read(q.p).supported and not M.onHubSafe(0,36) and not C.onBank(0,36),"actual exposed deck")
step(5.79943)
check(at(q.r,0,0),"exposed deck gained plaza-only exception")
check(E.read(q.p)==nil,"exposed stale interval published")
print("PASS real replacement body independently supported; genuine exposed route denied")
