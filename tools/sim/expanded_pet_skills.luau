-- Actual generated Harbor, authority-backed motion and genuine pet hatch.
-- No practice target, direct roster injection, warp, fake support or grant.
local A,B=once("A"),once("B")
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.6)
for _=1,180 do local g=workspace:FindFirstChild("MapExpansionPreview");if g and g:GetAttribute("PortalsWired")==true then break end;step(1/30) end
wait(.3)
local E=server.cache.AcceptedMovementEvidence
local function state(b) return petState[b.p.Name] end
local function flock(b)
 local n=0;for _ in (b.p:GetAttribute("Flock") or ""):gmatch("[^,]+") do n+=1 end;return n
end
local function action(b,...)
 context={player=b.p};Rep.Dock.PetAction:FireServer(...);context=nil;wait(.2)
end
local function walk(b,x,z)
 for _=1,6500 do
  local p=b.r.Position;local dx,dz=x-p.X,z-p.Z;local d=math.sqrt(dx*dx+dz*dz)
  if d<.06 then wait(.1);local e=E.read(b.p);check(e and e.supported and e.supportKind=="deck","actual accepted walk "..x..","..z);return end
  local go=math.min(d,18/30)
  b.r.CFrame=CFrame.new(p.X+dx/d*go,9,p.Z+dz/d*go)
  b.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
  step(1/30)
 end
 error("walk fail "..x..","..z)
end
local function path(b,points) for _,q in ipairs(points) do walk(b,q[1],q[2]) end end
local function calm(lane)
 local start=clock
 while clock-start<65 do
  local t=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch")
  local d,eta=C.wave(t,lane)
  if not d and eta>=9 then return end
  wait(.1)
 end
 error("no genuine calm window")
end
path(A,{{106,-192},{106,-182}})
math.randomseed(if SEED==4 then 1 else 3)
action(A,"Hatch","harbor");wait(1.3)
local id=if SEED==4 then "leviathan" else "sproutling"
check(state(A).owned[id]==1,"genuine hatched pet")
action(A,"Equip",id)
path(A,{{106,-192},{0,-192},{-32,-162},{-32,-20},{-8,-20},{0,0}})
calm(2)
path(A,{{19,-5.7},{47,-5.7},{49,0},{61,0},{64,-5.7},{102,-5.7},{126,0},{180,0},{180,36}})
check(flock(A)==0 and flock(B)==0,"clean genuine same-cell position")
local cell=M.RescueCells.StarterCells[6]
local target=M.RescueCells.starterSpots(cell)[1]
local aim=Vector3.new(target.x,9,target.z)
check((aim-A.r.Position).Magnitude<=30,"same cell aim in normal reach")
local tokens,credits=state(A).tokens,state(A).creditedDucks
-- New cell/bridge at (132,10) is within the old valid-aim beach range.
-- No cross-boundary legacy target may evade the same-cell private fence.
path(A,{{180,0},{132,0},{132,10}})
check((A.r.Position-Vector3.new(107,9,0)).Magnitude<=30,"old beach reachable in aim radius")
action(A,"Skill",Vector3.new(107,9,0))
check(flock(A)==0 and state(A).phase=="" and state(A).cooldownUntil==0,"new cell to old beach aim denied")
walk(A,132,0)
action(A,"Skill",Vector3.new(107,9,0))
check(flock(A)==0 and state(A).phase=="" and state(A).cooldownUntil==0,"new bridge to old beach aim denied")
path(A,{{180,0},{180,36}})
action(A,"Skill",Vector3.new(300,9,-58))
check(flock(A)==0 and state(A).phase=="" and state(A).cooldownUntil==0,"remote cell aim rejected")
action(A,"Skill",Vector3.new(180,9,0))
check(flock(A)==0 and state(A).phase=="" and state(A).cooldownUntil==0,"bridge/not same cell rejected")
-- Raw client root changed after last accepted motion; no step before request.
local saved=A.r.CFrame;A.r.CFrame=CFrame.new(saved.Position+Vector3.new(0,5,0))
context={player=A.p};Rep.Dock.PetAction:FireServer("Skill",aim);context=nil
A.r.CFrame=saved;wait(.2)
check(flock(A)==0 and state(A).phase=="" and state(A).cooldownUntil==0,"unaccepted raw-air root rejected")
-- Real target deck removal simulation: keep actual source support and deny only
-- target raycast. A cell envelope alone must not authorize the skill.
local ray=methods.Raycast
methods.Raycast=function(self,from,direction,params)
 if math.abs(from.X-target.x)<.01 and math.abs(from.Z-target.z)<.01 and from.Y==9 then return nil end
 return ray(self,from,direction,params)
end
action(A,"Skill",aim)
methods.Raycast=ray
check(flock(A)==0 and state(A).phase=="" and state(A).cooldownUntil==0,"target without actual deck rejected")
action(A,"Skill",aim)
if id=="leviathan" then
 check(state(A).phase=="orbit" and flock(A)==0,"charged actual skill begins without premature capture")
 wait(2.6);action(A,"Commit",aim)
end
local n=flock(A)
check(n>0 and n<=4 and flock(B)==0,"same-cell real skill capture only own physical ducks")
check(state(A).tokens==tokens and state(A).creditedDucks==credits,"skill alone awards no credit/token")
local taken=A.p:GetAttribute("Taken")
local count=0
for i=C.LegacySpotCount+1,#C.Spots do
 if taken:sub(i,i)=="2" then check(C.Spots[i].cell==cell.id,"only authored same cell id");count+=1 end
end
check(count==n,"exact physical expanded IDs")
local savedBefore=A.p:GetAttribute("Saved")
walk(A,180,58)
check(A.p:GetAttribute("Saved")==savedBefore+n and flock(A)==0,"physical local bank")
check(state(A).tokens==tokens+8*n and state(A).creditedDucks>credits,"actual bank separate species credits")
print("PASS genuine expanded "..id.." skill, accepted same-cell support/index, forged remote/bridge/raw-air/unsupported denied, actual bank and peer isolation")
