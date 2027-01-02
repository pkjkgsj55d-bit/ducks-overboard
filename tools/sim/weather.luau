-- Strict fake Roblox runs the actual server publisher and client weather entry points.
VERBOSE=false
clock=800 -- UTC 1800 start
local serverScript={Parent=true}
local server={}
local f=assert(loadstring(SRC.WorldEventsServer,"WorldEventsServer"))
setfenv(f,envFor(server,"WorldEventsServer",serverScript))
resume(coroutine.create(f),server)
local state=Rep.Dock.WorldEventState
local player,root=addPlayer("Weather",1366,768,2)
local camera=Instance.new("Camera"); camera.CameraType=Enum.CameraType.Custom; camera.CFrame=CFrame.new(0,12,12)
raw[workspace].p.CurrentCamera=camera
local parent={}
function parent:WaitForChild(n) assert(SRC[n]); return {__mod=n,Parent=self} end
local destroying=signal()
local clientScript={Parent=parent,Destroying=destroying}
local ctx={player=player}
local g=assert(loadstring(SRC.WorldEventsClient,"WorldEventsClient"))
setfenv(g,envFor(ctx,"WorldEventsClient",clientScript))
resume(coroutine.create(g),ctx)
local gui=player.PlayerGui.WorldEventLookout
local card=gui.HarborWeather
local title,caption
for _,item in ipairs(card:GetChildren()) do
 if item:IsA("TextLabel") then if item.TextSize==14 then title=item else caption=item end end
end
assert(title and caption)
local function equal(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function fx() return workspace:FindFirstChild("LocalHarborPhenomena") end
local function jumpTo(t) clock=t-1000; step(0) end
local E=server.cache.WorldEvents
setSize(gui,1366,768); step(0)
equal(state:GetAttribute("ActiveCycle"),1); equal(card.Visible,true)
assert(title.Text:find("08:00",1,true)); assert(fx())
local same=fx(); local near=0
for _,p in ipairs(same:GetChildren()) do
 assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery)
 if p.Name=="Nearby sky accent" then near+=1 end
end
assert(near>=8 and #same:GetChildren()<=24)
-- Cards and geometry yield to actual modal/camera/hatch/obby/urgent state; pooled
-- geometry resumes in the same active cycle, without allocation on every wave.
player:SetAttribute("LocalPetPanelOpen",true); step(1/30); equal(card.Visible,false); equal(fx(),nil)
player:SetAttribute("LocalPetPanelOpen",false); step(1/30); equal(card.Visible,true); equal(fx(),same)
player:SetAttribute("LocalRescueJournalOpen",true); step(1/30); equal(card.Visible,false); equal(fx(),nil)
player:SetAttribute("LocalRescueJournalOpen",false); step(1/30); equal(fx(),same)
camera.CameraType=Enum.CameraType.Scriptable; step(1/30); equal(card.Visible,false); equal(fx(),nil)
camera.CameraType=Enum.CameraType.Custom; step(1/30); equal(fx(),same)
local hatch=Instance.new("ScreenGui"); hatch.Name="HatchCinema"; hatch.Parent=player.PlayerGui
step(1/30); equal(card.Visible,false); equal(fx(),nil); hatch:Destroy(); step(1/30); equal(fx(),same)
player:SetAttribute("SecretObbyActive",true); step(1/30); equal(card.Visible,false); equal(fx(),nil)
player:SetAttribute("SecretObbyActive",false); step(1/30); equal(fx(),same)
player:SetAttribute("LowFX",true); step(1/30); equal(card.Visible,true); equal(fx(),nil)
player:SetAttribute("LowFX",false); step(1/30); equal(fx(),same)
root.CFrame=CFrame.new(0,5,0); step(1/30); equal(card.Visible,false); equal(fx(),nil)
root.CFrame=CFrame.new(0,9,0); step(1/30); equal(card.Visible,true); equal(fx(),same)
-- Actual urgent on-pier wave cue, not just water: time 16 seconds after epoch,
-- lane 1 crest approaching near its current position; maintain safe height.
Rep.Dock:SetAttribute("Epoch",workspace:GetServerTimeNow()-16)
root.CFrame=CFrame.new(0,9,-31); root.AssemblyLinearVelocity=Vector3.zero
step(1/30); equal(card.Visible,false); equal(fx(),nil)
root.CFrame=CFrame.new(0,9,0); step(1/30); equal(card.Visible,true); equal(fx(),same)
-- Actual layout entrypoint, including deliberately hidden tiny extreme screen.
for _,d in ipairs({{750,330},{844,390},{390,844},{1024,768},{1366,768},{1920,1080},{320,480}}) do
 setSize(gui,d[1],d[2]); step(1/30); equal(card.Visible,true)
end
setSize(gui,280,300); step(1/30); equal(card.Visible,false); equal(fx(),same)
setSize(gui,1366,768); step(1/30)
-- Exact end inactive and future name; old marker can never fake an active event.
jumpTo(2279.5); assert(title.Text:find("00:01",1,true)); assert(fx())
jumpTo(2280); equal(card.Visible,true); equal(fx(),nil); equal(caption.Text,"Starts in 22:00")
assert(title.Text=="Next: "..E.at(3600).event.name)
-- At the next boundary both server and renderer run, confirming new event.
jumpTo(3599.99); equal(fx(),nil); equal(caption.Text,"Starts in 00:01")
jumpTo(3600); -- publication may be pending until next .5s poll
if state:GetAttribute("ActiveCycle")~=2 then equal(caption.Text,"Starts now / syncing"); equal(fx(),nil) end
step(.5); equal(state:GetAttribute("ActiveCycle"),2); assert(fx()); assert(title.Text:find("08:00",1,true))
-- Enumerate the six real VFX builders with actual source and verify max part count.
for i=3,8 do
 jumpTo(i*1800); step(.5)
 local weather=fx(); assert(weather)
 assert(#weather:GetChildren()<=24)
 assert(title.Text:find(E.at(i*1800).event.name,1,true))
 if E.at(i*1800).event.id=="meteor_shower" then
  local heads,tails=0,0
  local sizes={}
  for _,piece in ipairs(weather:GetChildren()) do
   assert(piece.Anchored and not piece.CanCollide and not piece.CanTouch and not piece.CanQuery and not piece.CastShadow)
   if piece.Name=="Meteor head" then heads+=1 else assert(piece.Name=="Meteor tail"); tails+=1; sizes[piece.Size.X]=true end
  end
  equal(heads,4); equal(tails,12)
  local tier=0 for _ in pairs(sizes) do tier+=1 end equal(tier,3)
  local function visibleAhead()
   local seen=false
   for _=1,80 do
    step(.1)
    for _,piece in ipairs(weather:GetChildren()) do
     if piece.Name=="Meteor head" and piece.Transparency<.9 then
      seen=true
      local d=piece.CFrame.Position-camera.CFrame.Position
      assert(d:Dot(camera.CFrame.LookVector)>35 and d.Y>0 and d.Magnitude<210,"meteor should be visible ahead, above sea")
      assert(piece.Transparency>=.26,"meteor too bright")
     end
    end
   end
   assert(seen,"meteor must be visible during its actual animation")
  end
  visibleAhead()
  player:SetAttribute("LowFX",true); step(.1); equal(fx(),nil)
  player:SetAttribute("LowFX",false); step(.1); equal(fx(),weather)
  player:SetAttribute("MapZone","outer")
  root.CFrame=CFrame.new(0,9,1000)
  camera.CFrame=CFrame.new(0,12,1012)
  step(.1); visibleAhead()
  player:SetAttribute("MapZone",nil); root.CFrame=CFrame.new(0,9,0); camera.CFrame=CFrame.new(0,12,12)
 end
 jumpTo(i*1800+480); equal(fx(),nil); equal(caption.Text,"Starts in 22:00")
end
destroying:Fire(); equal(fx(),nil); equal(player.PlayerGui:FindFirstChild("WorldEventLookout"),nil)
print("WorldEvents actual server + client strict sim passed: active/inactive, exact boundaries, all six FX, safe layout, urgent/modal/LowFX and cleanup")

