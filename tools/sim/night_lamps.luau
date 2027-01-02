-- Actual generated route heads + real Sky, map and lamp client.
VERBOSE=false
local function check(ok,why) assert(ok,why) end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.CanCollide=h[10] p.CanQuery=h[11] p.CanTouch=h[12] p.Anchored=h[13] p.LocalTransparencyModifier=0 p.Parent=g end

local M=require("./MapExpansionPolicy")
runScript("MapExpansion",{})
for _=1,90 do step(1/30) end
local p,r,body=addPlayer("NightReview",844,390,2)
p:SetAttribute("MapZone","starter")
local camera=Instance.new("Camera") camera.CameraType=Enum.CameraType.Custom camera.CFrame=CFrame.new(0,15,-192)
raw[workspace].p.CurrentCamera=camera
local L=svcget("Lighting")
for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do local i=Instance.new(n[1]) i.Name=n[2] i.Parent=L end
L.Brightness=2 L.ClockTime=16.15 L.FogEnd=570 L.ExposureCompensation=-.14 L.Ambient=Color3.fromHex("6B7C96") L.OutdoorAmbient=Color3.fromHex("93A6BC") L.FogColor=Color3.fromHex("BFE2FF")
Rep.Dock:SetAttribute("Epoch",0)
L.CoastalAtmosphere.Density=.285 L.CoastalAtmosphere.Haze=1.15 L.CoastalAtmosphere.Color=Color3.fromHex("BFE2FF") L.CoastalAtmosphere.Decay=Color3.fromHex("8FCBEF")
L.IslandGrade.Saturation=-.075 L.IslandGrade.Contrast=.1 L.IslandGrade.TintColor=Color3.fromHex("FFFDF8")
L.LateSun.Intensity=.035
runScript("WorldEventsServer",{})
local sky=runScript("Sky",{player=p})
local lamps=runScript("NightLamps",{player=p})
local function wait(s) for _=1,math.ceil(s*20) do step(.05) end end
local function lit()
 local result={}
 for _,x in workspace:GetDescendants() do
  if x.Name=="Garden dusk glow" then
   check(x:IsA("PointLight") and x.Enabled and not x.Shadows and x.Range==24 and x.Brightness<=1.06,"light quality/budget")
   check(x.Parent.Material==Enum.Material.Neon and x.Parent:IsA("BasePart"),"not an actual authored head")
   check((x.Parent.Position-r.Position).Magnitude<65,"distant light")
   table.insert(result,x)
  end
 end
 check(#result<=6,"too many lights")
 return result
end
local function move(x,z) r.CFrame=CFrame.new(x,9,z) wait(.7) end
workspace:SetAttribute("TestTime",1080) workspace:SetAttribute("TestWeather","clear")
move(0,-192) wait(3)
local lights=lit() check(#lights>=4,"spawn remained unlit")
local original=lights[1].Parent
local foreign=Instance.new("PointLight") foreign.Name="Foreign" foreign.Parent=original wait(.5)
check(not original:FindFirstChild("Garden dusk glow") and foreign.Parent==original,"duplicate existing light")
foreign:Destroy() original.Parent=nil wait(.5)
check(not original:FindFirstChild("Garden dusk glow"),"light retained on detached streamed head")
original.Parent=groups.MainSpawnHub wait(.5)
check(#lit()>=4,"lost spawn lights after stream arrival")
move(100,-100) check(#lit()==0,"retired field still lit")
move(106,-192) check(#lit()>=2,"egg plaza lamps absent")
for _,x in lit() do check(x.Parent:IsDescendantOf(groups.MainSpawnHub),"unrelated marker across route") end
p:SetAttribute("LowFX",true) wait(.5) check(#lit()==0,"lowfx retained real lights")
p:SetAttribute("LowFX",false) wait(.5) check(#lit()>=2,"did not restore lights")
camera.CameraType=Enum.CameraType.Scriptable wait(.5) check(#lit()==0,"cinematic light")
camera.CameraType=Enum.CameraType.Custom wait(.5) check(#lit()>=2,"cinematic restore")
p:SetAttribute("MapZone","stormglass") wait(.5) check(#lit()==0,"stale main light in portal area")
p:SetAttribute("MapZone","starter") wait(.5) check(#lit()>=2,"return")
local outer=workspace.MapExpansionPreview.outer
local watch=nil
for _,head in outer:GetDescendants() do if head:IsA("BasePart") then head.LocalTransparencyModifier=0 if head.Name=="Watch light" then watch=head end end end
check(watch,"authored coral watch absent")
p:SetAttribute("MapZone","outer") move(watch.Position.X,watch.Position.Z) wait(.5)
check(watch:FindFirstChild("Garden dusk glow"),"outer watch unlit")
p:SetAttribute("MapZone","stormglass") wait(.5) check(not watch:FindFirstChild("Garden dusk glow"),"outer stale glow")
p:SetAttribute("MapZone","starter") move(106,-192) wait(.5)
workspace:SetAttribute("TestTime",360) wait(3) check(#lit()==0,"day remained lit")
workspace:SetAttribute("TestTime",1080) wait(3) check(#lit()>=2,"night cycle restore")
lamps.Destroying:Fire() wait(.5) check(#lit()==0,"script cleanup")
print("PASS night_lamps: generated spawn and egg plaza, six lights maximum, no new geometry, LowFX/stream/cinema/zone/day/cleanup")
