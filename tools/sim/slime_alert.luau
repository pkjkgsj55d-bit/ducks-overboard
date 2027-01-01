-- Strict deterministic source test for the confirmed UTC Slime Rain cycle.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","JumpProgressionPolicy","Main1HazardRules"}) do
    if not shared:FindFirstChild(n) then local h=make("Folder");h.Name=n;h.Parent=shared;data[h].mod=n end
end
local H=require("./Main1HazardRules")
clock=8000
runScript("WorldEventsServer",{})
local player,root=addPlayer("Slime",1366,768,2)
local camera=Instance.new("Camera")
camera.CameraType=Enum.CameraType.Custom
camera.CFrame=CFrame.new(0,12,12)
raw[workspace].p.CurrentCamera=camera
local client={player=player}; runScript("WorldEventsClient",client)
local gui=player.PlayerGui.WorldEventLookout
local alert=gui.SlimeRain
local spray=gui.SlimeSpray
local state=Rep.Dock.WorldEventState
setSize(gui,1366,768)
step(0)
assert(state:GetAttribute("EventId")=="slime_rain")
assert(state:GetAttribute("VariantsWired")==true and state:GetAttribute("VariantStatsWired")==true and state:GetAttribute("RewardsWired")==false)
assert(alert.Visible and not gui.HarborWeather.Visible and alert.Headline.Text=="SLIME RAIN")
assert(alert.Remaining.Text=="08:00" and #spray:GetChildren()==12)
assert(alert.HatchHint.Text=="20% SLIME HATCH CHANCE")
local baseline=created
for i=1,60 do step(1/30) end
assert(created==baseline and alert.Remaining.Text=="07:58")
for _,d in {{750,330},{844,390},{390,844},{320,480},{1024,768},{1366,768},{1920,1080}} do
    setSize(gui,d[1],d[2])
    step(0)
    assert(alert.Visible and not alert.Active)
    assert(alert.HatchHint.Visible)
    local compact=d[1]<940 or d[2]<330
    assert(alert.HatchHint.Text==(if compact then "20% SLIME HATCH ODDS" else "20% SLIME HATCH CHANCE"))
    assert(alert.HatchHint.Position.Y.Offset+alert.HatchHint.Size.Y.Offset<=alert.Size.Y.Offset)
end
player:SetAttribute("LowFX",true)
step(0)
assert(alert.Visible and not spray.Visible and alert.Jelly.Rotation==0)
player:SetAttribute("LowFX",false)
player:SetAttribute("LocalPetPanelOpen",true)
step(0)
assert(not alert.Visible and not spray.Visible)
player:SetAttribute("LocalPetPanelOpen",false)
for _,key in {"LocalUpgradeOpen","LocalFastTravelOpen"} do
    player:SetAttribute(key,true);step(0)
    assert(not alert.Visible and not spray.Visible)
    player:SetAttribute(key,false);step(0)
end
root.CFrame=CFrame.new(0,5,0)
step(0)
assert(not alert.Visible and not spray.Visible)
root.CFrame=CFrame.new(0,9,0)
-- Exact current same-zone giant forecast (not a fabricated danger boolean).
local map=Instance.new("Model");map.Name="MapExpansionPreview";map.Parent=workspace
Rep.Dock:SetAttribute("HazardsWired",true)
local hit
for t=8010,8470,.1 do
    local f=H.forecast(t+1000,0,600,58,0)
    if f and f.active and f.seconds>0 and f.seconds<=1.8 then hit=t;break end
end
assert(hit,"no real giant arrival during Slime Rain")
clock=hit
root.CFrame=CFrame.new(0,9,600)
player:SetAttribute("MapZone","outer")
step(0)
local actual=H.forecast(workspace:GetServerTimeNow(),root.Position.X,root.Position.Z,58,root.AssemblyLinearVelocity.Z); assert(actual and actual.active and actual.seconds<=1.8 and client.cache.Main1HazardRules); assert(not alert.Visible and not spray.Visible,"actual Outer imminent danger did not suppress")
Rep.Dock:SetAttribute("HazardsWired",false);step(0)
assert(alert.Visible and spray.Visible,"inactive hazard suppressed")
Rep.Dock:SetAttribute("HazardsWired",true)
player:SetAttribute("MapZone","stormglass");step(0)
assert(alert.Visible and spray.Visible,"foreign zone applied Outer hazard")
player:SetAttribute("MapZone","outer")
root.CFrame=CFrame.new(0,9,420);step(0)
assert(alert.Visible and spray.Visible,"calm Outer hub suppressed")
player:SetAttribute("MapZone","starter")
root.CFrame=CFrame.new(0,9,0)
state:SetAttribute("ActiveCycle",-1)
step(0)
assert(not alert.Visible and #spray:GetChildren()==0)
state:SetAttribute("ActiveCycle",5)
clock=8479.5
step(0)
assert(alert.Remaining.Text=="00:01" and alert.Visible)
clock=8480
step(0)
assert(not alert.Visible and gui.HarborWeather.Visible and #spray:GetChildren()==0)
print("PASS Slime Rain active timer, 7 layouts, LowFX, controls, hazard, stale cycle, expiry and pooled droplets")
