-- Genuine Starter hatch/equip, real ferry, authoritative Outer motion and IDs.
-- Seed1 common scoop + non-authoritative practice; seed2 mythic charge/commit.
-- Seed3 mythic natural expiry (requires composed accepted Outer Pet.tick).
-- Seed4 actual client dock visibility on genuine server tenancy.
-- No injected profile, fake roster, client grant, warp or practice pickups.
local A,B=once("A"),once("B")
raw[A.p].p.UserId=701;raw[B.p].p.UserId=702 -- fixture identity only; no profile or roster injection
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
wait(.7)
local geometry=workspace:FindFirstChild("MapExpansionPreview")
for _=1,180 do if geometry and geometry:GetAttribute("PortalsWired")==true then break end;step(1/30);geometry=workspace:FindFirstChild("MapExpansionPreview") end
local E=server.cache.AcceptedMovementEvidence
local Transit=server.cache.MapExpansionSession
local O=server.cache.OuterRescueRoute
local function state(b)return petState[b.p.Name]end
local function held(b)return b.p:GetAttribute("Flock") or "" end
local function count(b)local n=0;for _ in held(b):gmatch("[^,]+") do n+=1 end;return n end
local function action(b,...)
 context={player=b.p};Rep.Dock.PetAction:FireServer(...);context=nil;wait(.2)
end
local function event(b,kind)
 local n=0;for _,e in ipairs(events) do if e.to==b.p.Name and e[1]==kind then n+=1 end end;return n
end
local function walk(b,x,z)
 for _=1,7000 do
  local at=b.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx^2+dz^2)
  if d<.03 then b.r.AssemblyLinearVelocity=Vector3.zero;wait(.3);local e=E.read(b.p)
   check(e and e.supported and e.supportKind=="deck","actual supported walk "..x..","..z);return end
  local go=math.min(d,16/30)
  b.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
  b.r.AssemblyLinearVelocity=Vector3.new(dx/d*16,0,dz/d*16)
  step(1/30)
 end
 error("walk "..x..","..z)
end
local function path(b,points)for _,q in ipairs(points)do walk(b,q[1],q[2])end end
local function calm(lane)
 for _=1,2400 do local t=workspace:GetServerTimeNow()-Rep.Dock:GetAttribute("Epoch");local w,eta=C.wave(t,lane)
  if not w and eta>=9 then return end;step(1/30) end
 error("calm")
end
local function prompt(id)
 local m=geometry:FindFirstChild(id)
 for _,x in ipairs(m:GetDescendants())do if x:IsA("ProximityPrompt") then return x end end
 error("prompt")
end
path(A,{{106,-192},{106,-182}})
math.randomseed(if SEED==2 or SEED==3 then 1 else 3)
action(A,"Hatch","harbor");wait(1.3)
local pet=if SEED==2 or SEED==3 then "leviathan" else "sproutling"
check(state(A).owned[pet]==1,"genuine pet hatched")
action(A,"Equip",pet)
check(state(A).equipped==pet,"genuine owned equip")
local skillDock,client
if SEED==4 then
 local cas=Instance.new("ContextActionService")
 local oldService=game.GetService
 game.GetService=function(g,n) if n=="ContextActionService" then return cas end return oldService(g,n) end
 function methods.BindAction()end;function methods.UnbindAction()end
 function methods.GetGuiInset()return Vector2.zero,Vector2.zero end
 function methods.GetMouseLocation()return Vector2.zero end
 function methods.GetGuiObjectsAtPosition()return{}end
 task.defer=function(f)task.delay(0,f)end
 local makeTween=methods.Create
 methods.Create=function(...)local x=makeTween(...);x.Completed=signal();x.Cancel=function()end;return x end
 LASTINPUT=Enum.UserInputType.Touch
 local ctx={player=A.p,cache={PetMeshes={get=function()return nil end,request=function()end,create=function()return nil end},HatchCinema={prepare=function()end}}}
 client=runScript("PetClient",ctx)
 local gui=assert(A.p.PlayerGui:FindFirstChild("PetLookout"))
 for _,o in ipairs(gui:GetDescendants())do if o:IsA("GuiObject") and not o.Size then raw[o].p.Size=UDim2.fromOffset(100,100)end end
 setSize(gui,844,390);action(A,"State");wait(.3)
 skillDock=assert(gui:FindFirstChild("OuterPetSkillDock"))
 check(not skillDock.Visible,"actual Starter client hides live skill and passive HUD")
end
path(A,{{106,-192},{0,-192},{-32,-162},{-32,-20},{-8,-20},{0,0}})
calm(2)
walk(A,14,0)
local tok,credits=state(A).tokens,state(A).creditedDucks
-- Old live Starter skill could pick this real authored duck from the bank.
-- Spoofing only the mirror cannot authorize the actual Outer tenancy.
local oldZone=A.p:GetAttribute("MapZone")
A.p:SetAttribute("MapZone","outer")
action(A,"Skill",Vector3.new(29,9,0))
A.p:SetAttribute("MapZone",oldZone)
check(held(A)=="" and state(A).phase=="" and state(A).cooldownUntil==0,"Starter live skill denied")
if SEED==1 or SEED==4 then
 -- Pure Studio preview can use retained actual Starter bank; no player
 -- profile/roster grant, even though temporary visual targets are emitted.
 action(A,"Preview","leviathan","Skill")
 check(state(A).preview=="leviathan","Studio-only preview selected")
 if skillDock then check(skillDock.Visible,"Starter Studio visual practice controls") end
 action(A,"Skill",Vector3.new(14,9,0))
 check(state(A).phase=="orbit" and held(A)=="","pure practice phase")
 wait(2.6);action(A,"Commit",Vector3.new(14,9,0))
 check(held(A)=="" and state(A).tokens==tok and state(A).creditedDucks==credits and state(A).phase=="","practice targets cannot grant progression")
 action(A,"Equip",pet)
 check(state(A).preview=="" and state(A).equipped==pet,"owned equip ends preview")
 if skillDock then check(not skillDock.Visible,"Starter live controls hide after preview") end
end
wait(10.2);calm(2)
walk(A,20,0);walk(A,21,0)
check(held(A)=="" and event(A,"PassivePulse")==0,"no Starter passive capture even after ready")
walk(A,0,0);calm(4)
for i,q in ipairs(M.RescueCells.FerryWaypoints)do
 if i==6 then calm(3) end
 walk(A,q.x,q.z)
end
check(held(A)=="" and count(B)==0,"genuine empty ferry approach")
context={player=A.p};prompt("main1_ferry").Triggered:Fire(A.p);context=nil;wait(.2)
check(Transit.zone(A.p)=="outer" and Transit.zone(B.p)=="starter","actual private Outer tenancy")
if SEED==4 then
 wait(.3)
 check(skillDock.Visible,"actual Outer client skill dock visible after ferry")
 local cast=assert(skillDock:FindFirstChild("OuterPetSkillCast"))
 check(cast.Visible,"actual Outer skill action visible")
 client.Destroying:Fire()
 print("PASS ACTUAL OUTER PET CLIENT ZONE CONTROLS")
 return
end
-- Original north island is calm and source is inside island, outside contact
-- or passive radius of the first real Outer duck. Aim is normal 30-stud range.
walk(A,0,326)
local target=O.Spots[1]
local aim=Vector3.new(target.x,9,target.z)
check((aim-A.r.Position).Magnitude>10 and (aim-A.r.Position).Magnitude<30,"actual target within manual only range")
check(held(A)=="","empty before skill")
local beforeCool=state(A).cooldownUntil
action(A,"Skill",Vector3.new(29,9,0))
check(held(A)=="" and state(A).phase=="" and state(A).cooldownUntil==beforeCool,"Starter/global wrong-zone aim denied")
action(A,"Skill",Vector3.new(0,9,330))
check(held(A)=="" and state(A).phase=="" and state(A).cooldownUntil==beforeCool,"bridge cross-region aim denied")
local saved=A.r.CFrame;A.r.CFrame=CFrame.new(saved.Position+Vector3.new(0,5,0))
context={player=A.p};Rep.Dock.PetAction:FireServer("Skill",aim);context=nil
A.r.CFrame=saved;wait(.2)
check(held(A)=="" and state(A).phase=="" and state(A).cooldownUntil==beforeCool,"unaccepted raw-air pose denied")
local ray=methods.Raycast
methods.Raycast=function(self,from,direction,params)
 if math.abs(from.X-target.x)<.01 and math.abs(from.Z-target.z)<.01 and from.Y==9 then return nil end
 return ray(self,from,direction,params)
end
action(A,"Skill",aim);methods.Raycast=ray
check(held(A)=="" and state(A).phase=="" and state(A).cooldownUntil==beforeCool,"real target missing support denied")
action(A,"Skill",aim)
if SEED==2 or SEED==3 then
 check(state(A).phase=="orbit" and held(A)=="","owned mythic starts phase, no premature capture")
 if SEED==3 then wait(8) else wait(2.6);action(A,"Commit",aim) end
end
local n=count(A)
check(n>0 and n<=4 and count(B)==0,"real Outer skill capture own pickups")
local function onlyOuter()
 local starter=A.p:GetAttribute("Taken") or "";check(starter==string.rep("2",#C.Spots),"all retired Starter IDs remain inert")
 local bits=A.p:GetAttribute("OuterTaken") or "";local _,outerCount=bits:gsub("2","2")
 check(outerCount==count(A),"every held physical pickup is a private Outer global ID")
end
onlyOuter()
check(state(A).tokens==tok and state(A).creditedDucks==credits,"skill has no wallet grant")
check(A.p:GetAttribute("OuterTaken"):sub(1,1)=="2","real local Outer site captured")
local captured=held(A)
action(A,"Skill",aim)
check(held(A)==captured,"cooldown and duplicate target")
-- Passive pulse in the same dry legacy island, outside normal pickup radius.
walk(A,0,286);wait(10.2)
local pulses=event(A,"PassivePulse")
walk(A,0,284);walk(A,0,283)
check(event(A,"PassivePulse")>pulses and count(A)>n,"real Outer passive pulse")
onlyOuter()
local carried=count(A);local savedBefore=A.p:GetAttribute("Saved")
walk(A,0,420)
check(held(A)=="" and A.p:GetAttribute("Saved")==savedBefore+carried,"real Outer physical bank")
check(state(A).tokens==tok+8*carried and state(A).creditedDucks>credits,"actual bank separate earned multipliers")
check(count(B)==0 and state(B).tokens==40,"peer unaffected")
print("PASS OUTER ONLY PET SKILL/PASSIVE",pet,carried)