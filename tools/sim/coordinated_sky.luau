-- Actual shared publication, client lighting + weather, and isolated visual pools.
VERBOSE=false
local function wait(s) for _=1,math.ceil(s*10) do step(.1) end end
local function check(ok,why) assert(ok,why) end
local E,W=require("./WorldEvents"),require("./Weather")
Rep.Dock:SetAttribute("Epoch",0)
local p,r=addPlayer("P",844,390,2) p:SetAttribute("MapZone","starter")
local camera=Instance.new("Camera") camera.CameraType=Enum.CameraType.Custom camera.CFrame=CFrame.new(20,15,60)
raw[workspace].p.CurrentCamera=camera
-- Weather-specific native API doubles; don't alter unrelated existing drivers.
RaycastParams=RaycastParams or {new=function() return {} end}
if not methods.Raycast then function methods.Raycast() return nil end end
Random={new=function() return {NextNumber=function(_,a,b) return a+(b-a)*math.random() end} end}
local L=svcget("Lighting") L.FogColor=Color3.new(.68,.92,1)
local function light(class,name)
 local x=make(class) x.Name=name x.Parent=L return x
end
local air=light("Atmosphere","CoastalAtmosphere") air.Density=.285 air.Haze=1.15 air.Color=Color3.fromHex("BFE2FF") air.Decay=Color3.fromHex("8FCBEF")
local grade=light("ColorCorrectionEffect","IslandGrade") grade.Saturation=-.075 grade.Contrast=.1 grade.TintColor=Color3.fromHex("FFFDF8")
local rays=light("SunRaysEffect","LateSun") rays.Intensity=.035
L.Brightness=2 L.ClockTime=16.15 L.FogEnd=570 L.ExposureCompensation=-.14 L.Ambient=Color3.fromHex("6B7C96") L.OutdoorAmbient=Color3.fromHex("93A6BC")
methods.GetMoonDirection=function() return Vector3.new(.5,.6,-.62).Unit end
methods.GetSunDirection=function() return Vector3.new(-.4,.7,.59).Unit end
runScript("WorldEventsServer",{})
local skyScript=runScript("Sky",{player=p})
local eventScript=runScript("EventSky",{player=p})
local weatherScript=runScript("WeatherClient",{player=p})
local function set(t) clock=t-1000; step(.1); wait(2) end
local function disk() local f=workspace:FindFirstChild("Event sky") return f and f:FindFirstChild("Celestial disk") end
local function fx() return workspace:FindFirstChild("Local weather") end
-- The selected reference's exact six asset faces, zero orientation, and
-- single mounted runtime sky. Celestial bodies retain active event ownership.
local selected={
 SkyboxBk="rbxassetid://13107325341",SkyboxDn="rbxassetid://13107329809",
 SkyboxFt="rbxassetid://13107334845",SkyboxLf="rbxassetid://13107337703",
 SkyboxRt="rbxassetid://13107340396",SkyboxUp="rbxassetid://13107344387",
}
local function chosen(name,celestial)
 local found=0
 for _,x in L:GetChildren() do if x:IsA("Sky") then found+=1 end end
 check(found==1,"duplicate mounted sky")
 local sky=L:FindFirstChild(name)
 check(sky and sky.CelestialBodiesShown==celestial,"wrong sky/celestial owner")
 for property,uri in pairs(selected) do check(sky[property]==uri,"wrong selected sky face "..property) end
 check(sky.SkyboxOrientation.X==0 and sky.SkyboxOrientation.Y==0 and sky.SkyboxOrientation.Z==0,"wrong selected sky orientation")
 return sky
end
-- Check even the mount event: a synchronous swap never exposes two Skies.
local skyMounts=0
local onAdd=L.DescendantAdded:Connect(function(x)
 if x:IsA("Sky") then
  local n=0
  for _,child in L:GetChildren() do if child:IsA("Sky") then n+=1 end end
  check(n==1,"duplicate sky during mount")
  skyMounts+=1
 end
end)
-- Pure daytime/night inputs, actual Lighting writer. Native readability still needs Studio review.
workspace:SetAttribute("TestTime",360) workspace:SetAttribute("TestWeather","clear")
wait(2) check(L.ClockTime>=6 and L.ClockTime<18 and L.Brightness>1.5,"day sky")
local normalSky=chosen("Harbor sky",true)
check(normalSky.StarCount==4200 and normalSky.SunAngularSize==14 and normalSky.MoonAngularSize==15,"normal celestial settings changed")
workspace:SetAttribute("TestTime",1080) wait(2) check(p:GetAttribute("Moonlight")>=.9 and L.ClockTime<6,"night sky")
check(chosen("Harbor sky",true)==normalSky,"night recreated selected sky")
local lum=function(c) return .3*c.R+.59*c.G+.11*c.B end
check(lum(L.OutdoorAmbient)>.5 and lum(L.Ambient)>.38,"dark floor")
-- Exact active published event and no uncommitted marker.
workspace:SetAttribute("TestTime",1080)
set(6*1800+50) check(E.at(workspace:GetServerTimeNow()).event.id=="blood_moon","expected blood moon")
check(p:GetAttribute("SkyEvent")=="blood_moon" and p:GetAttribute("SkyPower")>.8,"active event lost")
check(disk() and disk().Transparency<.1,"real event disc")
check(chosen("Harbor sky",true).MoonAngularSize<1,"two moons")
local state=Rep.Dock.WorldEventState
local committed=state:GetAttribute("ActiveCycle")
state:SetAttribute("ActiveCycle",-1); wait(.3); check(not disk() and p:GetAttribute("SkyEvent")=="","uncommitted event painted")
state:SetAttribute("ActiveCycle",committed); wait(.5); check(disk() and p:GetAttribute("SkyEvent")=="blood_moon","commit did not restore")
p:SetAttribute("SecretObbyActive",true); wait(.2); check(disk().Transparency==1,"obby event disc")
p:SetAttribute("SecretObbyActive",false); wait(.2); check(disk().Transparency<.1,"event did not resume")
set(6*1800+480); wait(2); check(not disk() and (p:GetAttribute("SkyEvent") or "")=="","event survived end")
-- Ordinary weather preview in test only, silent and nonphysical. Sky writes the attributes.
workspace:SetAttribute("TestTime",360) workspace:SetAttribute("TestWeather","downpour") wait(2)
local w=fx() check(w and w.Cloud.Falling.Rate>150 and w.Cloud.Falling.Enabled,"rain missing")
for _,x in ipairs(w:GetDescendants()) do
 if x:IsA("BasePart") then check(x.Anchored and not x.CanCollide and not x.CanTouch and not x.CanQuery and not x.CastShadow,"physical weather")
 else check(not x:IsA("Sound"),"unapproved weather sound") end
end
p:SetAttribute("LowFX",true); wait(.5)
check(w.Cloud.Falling.Rate<=130,"rain LowFX count")
local streaks=0 for _,x in ipairs(w:GetChildren()) do if x.Name=="Rain streak" and x.Transparency<1 then streaks+=1 end end
check(streaks>0 and streaks<=14,"rain LowFX streaks")
for _,name in ipairs({"HatchCinema","PortalTravel","HarborLoading"}) do
 local blocker=make("ScreenGui") blocker.Name=name blocker.Parent=p.PlayerGui
 wait(.3); check(not fx(),"rain overwrites "..name) blocker:Destroy(); wait(.5); check(fx()==w,"weather pool not reused")
end
p:SetAttribute("SecretObbyActive",true); wait(.3); check(not fx(),"rain in obby") p:SetAttribute("SecretObbyActive",false); wait(.5); check(fx()==w,"weather pool not resumed")
local old=methods.Raycast methods.Raycast=function() return {Instance=r} end wait(.7)
check(not w.Cloud.Falling.Enabled,"rain under roof") methods.Raycast=old
workspace:SetAttribute("TestWeather","fog"); wait(1) check(L.FogEnd>=380 and air.Density<.5,"fog too thick")
workspace:SetAttribute("TestWeather","storm"); wait(3)
local lowExp=L.ExposureCompensation
for _=1,280 do
 step(.1)
 check(math.abs(L.ExposureCompensation-lowExp)<.04,"LowFX sky flash")
 for _,x in ipairs(w:GetChildren()) do if x.Name=="Lightning" then check(x.Transparency==1,"LowFX lightning flash") end end
end
p:SetAttribute("LowFX",false)
local lit=false
for _=1,280 do
 step(.1)
 for _,x in ipairs(w:GetChildren()) do if x.Name=="Lightning" and x.Transparency<.9 then lit=true end end
end
check(lit,"full FX storm lacks bolt")
local blocker=make("ScreenGui") blocker.Name="HatchCinema" blocker.Parent=p.PlayerGui
wait(2); local exp=L.ExposureCompensation
for _=1,280 do step(.1); check(not fx() and math.abs(L.ExposureCompensation-exp)<.04,"hatch weather flash") end
blocker:Destroy()

workspace:SetAttribute("TestWeather","clear"); wait(1); check(not fx(),"clear weather leaves parts")
p:SetAttribute("MapZone","aurora"); wait(1); check(fx() and p:GetAttribute("Rain")==0 and L:FindFirstChild("Evening sky"),"Aurora evening/snow")
local eveningSky=chosen("Evening sky",false)
check(normalSky.Parent==nil,"normal sky still mounted in evening")
p:SetAttribute("MapZone","starter"); wait(1); check(not fx() and L:FindFirstChild("Harbor sky"),"zone owner cleanup")
check(chosen("Harbor sky",true)==normalSky and eveningSky.Parent==nil,"return recreated or leaked sky")
check(skyMounts==2,"unexpected sky mount churn") onAdd:Disconnect()
weatherScript.Destroying:Fire(); eventScript.Destroying:Fire(); skyScript.Destroying:Fire()
check(not fx() and not disk() and not L:FindFirstChild("Harbor sky") and not L:FindFirstChild("Evening sky") and normalSky.Parent==nil and eveningSky.Parent==nil and L.ClockTime==16.15 and L.Brightness==2,"teardown")
print("PASS coordinated sky, silent weather, event boundary, LowFX, hatch/obby/zone and teardown")
