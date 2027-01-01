-- Actual generated Harbor/Outer, private readiness and real hazard client scripts.
-- Only a client context's Workspace lookup is hidden; server geometry remains intact.
local function eq(got,expected,label) check(got==expected,label..": "..tostring(got).." != "..tostring(expected)) end
local function wait(s) for _=1,math.ceil(s*30) do step(1/30) end end
local Dock=Rep.Dock
eq(Dock:GetAttribute("HazardsWired"),false,"startup nonspatial false")
-- Advance before any player joins. Weather cycle starts at UTC 1800.
clock=800
for _=1,240 do
 if Dock:GetAttribute("HazardsWired")==true then break end
 step(1/30)
end
local geometry=workspace:FindFirstChild("MapExpansionPreview")
eq(Dock:GetAttribute("HazardsWired"),true,"actual server ready mirror")
eq(geometry:GetAttribute("HazardsWired"),true,"legacy spatial mirror")
local changes=0
Dock:GetAttributeChangedSignal("HazardsWired"):Connect(function() changes+=1 end)
local A=once("A")
raw[A.h].p.MaxHealth=100
local Transit=server.cache.MapExpansionSession
local H=server.cache.Main1HazardRules
serve("WorldEventsServer")
wait(.6)
local function walk(x,z)
 for _=1,6500 do
  local at=A.r.Position;local dx,dz=x-at.X,z-at.Z;local d=math.sqrt(dx*dx+dz*dz)
  if d<.06 then
   A.r.AssemblyLinearVelocity=Vector3.zero
   wait(.10)
   local e=server.cache.AcceptedMovementEvidence.read(A.p)
   check(e and e.supported and e.supportKind=="deck","actual supported route "..x..","..z)
   return
  end
  local go=math.min(d,18/30)
  A.r.CFrame=CFrame.new(at.X+dx/d*go,9,at.Z+dz/d*go)
  A.r.AssemblyLinearVelocity=Vector3.new(dx/d*18,0,dz/d*18)
  step(1/30)
 end
 error("actual walk failed")
end
local function path(points) for _,q in ipairs(points) do walk(q[1],q[2]) end end
path({{-32,-162},{-32,-20},{-8,-20},{0,0}})
local function calm(lane)
 for _=1,1800 do
  local w,eta=C.wave(workspace:GetServerTimeNow()-Dock:GetAttribute("Epoch"),lane)
  if not w and eta>=9 then return end
  step(1/30)
 end
 error("no calm interval")
end
calm(4)
for i,q in ipairs(M.RescueCells.FerryWaypoints) do
 if i==6 then calm(3) end
 walk(q.x,q.z)
end
eq(A.p:GetAttribute("Flock"),"","pickup-free crossing")
local gate=geometry.main1_ferry
local anchor=gate:FindFirstChild("Server transit prompt anchor")
local prompt=anchor.VerifiedTransit
context={player=A.p};prompt.Triggered:Fire(A.p);context=nil;wait(.8)
eq(Transit.zone(A.p),"outer","genuine ferry")
-- Reach the challenge at a time with no active crest and still enough weather.
local function calmOuter()
 for _=1,3000 do
  local t=workspace:GetServerTimeNow()
  if not M.waveAt("outer",H.Lane,t) and not M.waveAt("outer",H.Lane,t+11) then return end
  step(1/30)
 end
 error("no calm Outer interval")
end
calmOuter()
walk(0,518);walk(0,565)
local camera=Instance.new("Camera");camera.CameraType=Enum.CameraType.Custom
camera.CFrame=CFrame.new(0,16,565)
raw[workspace].p.CurrentCamera=camera
local client={player=A.p}
local oldFind=methods.FindFirstChild
local hidden=false
methods.FindFirstChild=function(s,n)
 if hidden and context==client and s==workspace and n=="MapExpansionPreview" then return nil end
 return oldFind(s,n)
end
local lookout=runScript("Lookout",client)
local wave=runScript("MapExpansionWaves",client)
local weather=runScript("WorldEventsClient",client)
local hud=A.p.PlayerGui.Lookout
local card=A.p.PlayerGui.WorldEventLookout.HarborWeather
setSize(hud,1366,768);setSize(A.p.PlayerGui.WorldEventLookout,1366,768)
local function forecast()
 return H.forecast(workspace:GetServerTimeNow(),A.r.Position.X,A.r.Position.Z,58,0)
end
local function warning()
 if hud.DisplayOrder~=5 then return false end
 for _,x in ipairs(hud:GetDescendants()) do
  if x:IsA("TextLabel") and x.Parent.Visible and x.Text:find("DODGE:",1,true) then return true end
 end
 return false
end
local function crest()
 local pool=workspace:FindFirstChild("LocalLargeWaveScalePreview")
 local foam=pool and pool:FindFirstChild("Foam crest")
 local w=M.waveAt("outer",H.Lane,workspace:GetServerTimeNow())
 return foam and w and foam.Transparency<1 and math.abs(foam.Size.X-w.span)<.001
    and math.abs(foam.Size.Z-w.width)<.001
end
local function weatherHidden()
 return not card.Visible and not workspace:FindFirstChild("LocalHarborPhenomena")
end
-- Observe an actual approaching crest before impact. Same clock/render path for
-- all clients; no server flag or replicated MapZone is forged.
for _=1,2400 do
 local f=forecast()
 if f and f.active and f.seconds<=1.68 and f.seconds>=1.30 then break end
 step(1/30)
end
local f=forecast()
check(f and f.active and f.seconds>1 and f.seconds<1.8,"urgent crest window")
wait(.07)
check(warning() and crest() and weatherHidden(),"normal urgent warning, exact crest and suppressed weather")
hidden=true
wait(.07)
local a,b,c=warning(),crest(),weatherHidden()
print("CLIENT ROOT ABSENT",a,b,c)
check(a and b and c,"spatial detach lost urgent warning, live geometry or weather suppression")
eq(geometry.Parent,workspace,"server world retained")
eq(Transit.zone(A.p),"outer","private zone retained")
eq(Dock:GetAttribute("HazardsWired"),true,"client absence must not alter readiness")
eq(changes,0,"unchanged readiness does not republish")
hidden=false;wait(.07)
check(warning() and crest() and weatherHidden(),"local model restored, stable urgent presentation")
-- Actual server loss: remove a trusted gate, not just its client projection.
local credits=petState[A.p.Name].creditedDucks
local tokens=petState[A.p.Name].tokens
local saved=A.p:GetAttribute("Saved")
anchor.Parent=nil
wait(.13)
eq(Dock:GetAttribute("HazardsWired"),false,"authority loss clears nonspatial")
eq(geometry:GetAttribute("HazardsWired"),false,"authority loss clears legacy")
eq(Transit.zone(A.p),"starter","existing authoritative recovery")
eq(petState[A.p.Name].creditedDucks,credits,"loss no credits")
eq(petState[A.p.Name].tokens,tokens,"loss no tokens")
eq(A.p:GetAttribute("Saved"),saved,"loss no physical bank")
eq(changes,1,"one false transition")
anchor.Parent=gate
wait(.13)
eq(Dock:GetAttribute("HazardsWired"),true,"actual readiness restored")
eq(changes,2,"one true restoration")
-- Complete authoritative root absence also clears, then actual reparent
-- restores; the existing gate references remain genuine instances.
geometry.Parent=nil;wait(.13)
eq(Dock:GetAttribute("HazardsWired"),false,"authoritative root absence")
geometry.Parent=workspace;wait(.13)
eq(Dock:GetAttribute("HazardsWired"),true,"authoritative root reappearance")
eq(changes,4,"exact lifecycle transitions")
check(not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"no live or false preview while starter")
wave.Destroying:Fire();weather.Destroying:Fire();lookout.Destroying:Fire()
methods.FindFirstChild=oldFind
print("PASS actual nonspatial readiness lifecycle, client-only absence preserves urgent HUD/exact live crest/weather suppression and private recovery remains reward-free")

