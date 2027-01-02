-- Final combined visual integration through actual connected-zone lifecycle.
-- Only the strict engine is faked; the actual UI/sky/zone graphics code executes.

-- Populate actual generated starter Harbor parts in addition to the analytic support
-- fixture, so all local cosmetic modules can execute from real authored geometry.
local groups={}
for _,h in HARBOR do
 local g=groups[h[1]]
 if not g then g=Instance.new("Model");g.Name=h[1];g.Parent=harbor;groups[h[1]]=g end
 local p=Instance.new(h[3]);p.Name=h[2];p.Size=Vector3.new(unpack(h[4]))
 p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6]));p.Material=Enum.Material[h[7]]
 if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end
 p.Transparency=h[9];p.CanCollide=h[10];p.CanQuery=h[11];p.CanTouch=h[12];p.Anchored=h[13];p.Parent=g
end
local supports={}
for _,root in ipairs({harbor,geometry}) do
 for _,p in ipairs(root:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then
  check(p.Anchored and type(p:GetAttribute("Sway"))~="number","authoritative support never advertises cosmetic sway")
  supports[p]=p.CFrame
 end end
end
if not shared:FindFirstChild("SkyLanterns") then local h=make("Folder");h.Name="SkyLanterns";h.Parent=shared;data[h].mod="SkyLanterns" end

for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do
 local i=Instance.new(n[1]); i.Name=n[2]; i.Parent=svcget("Lighting")
end
local camera=Instance.new("Camera");camera.CameraType=Enum.CameraType.Custom;camera.CFrame=CFrame.new(A.r.Position+Vector3.new(0,7,12));raw[workspace].p.CurrentCamera=camera
runScript("WorldEventsServer",{})
-- This particular combined view audits the existing bright afternoon route.
-- Choose an actual authored DayNight look, not a forced Lighting value.
-- coordinated_sky independently exercises the real night/weather/event cycle.
workspace:SetAttribute("TestTime",410)
workspace:SetAttribute("TestWeather","clear")
local ctx={player=A.p}
for _,n in {"Lookout","Sky","Scenery","Cozy","Ambience","Wildlife","Beaches","SkyLanternsClient","MapExpansionWaves","OuterRescue","WorldEventsClient"} do runScript(n,ctx) end
setSize(A.p.PlayerGui.Lookout,844,390)
for _=1,40 do step(1/20) end
check(A.p:GetAttribute("MapZone")=="outer","actual local tenancy matches server")
local function findText(root,needle)
 for _,x in ipairs(root:GetDescendants()) do if x:IsA("TextLabel") and x.Text:find(needle,1,true) then return true end end
 return false
end
check(findText(A.p.PlayerGui.Lookout,"Outer Harbor"),"actual relocated outer HUD label")
local L=svcget("Lighting")
check(L.ClockTime>=13.59 and L.ClockTime<=16.91 and L.Brightness>=2.34,"bright daytime/golden sky")
check(A.p.PlayerGui:FindFirstChild("WorldEventLookout")~=nil,"real weather UI coexistence")
check(workspace:FindFirstChild("Backdrop")~=nil,"actual relocated scenery client initialized")
local eggs=workspace:FindFirstChild("PetEggs")
check(eggs and #eggs["Harbor Egg Reliquary"].EggMapArt:GetChildren()==26 and #eggs["Rift Egg Reliquary"].EggMapArt:GetChildren()==42,"both actual decorated egg stations")
local route=workspace:FindFirstChild("LocalOuterRescue")
check(route~=nil,"actual outer rescue renderer available following physical crossing")
local total,count=0,0
for _,p in ipairs(route:GetChildren()) do if p.Name=="Bank ring" then
 count+=1;total+=p.Position.Z
 check(not p.CanCollide and not p.CanQuery and not p.CanTouch,"bank ring visual only")
end end
check(count==24 and math.abs(total/count-420)<.01,"24 actual ring parts centered at new outer hub")
local function visualWave(low)
 local t=workspace:GetServerTimeNow();local w=M.waveAt("outer",3,t)
 if not w then return nil end
 local f=workspace:FindFirstChild("LocalLargeWaveScalePreview")
 if not f or #f:GetChildren()~=4 then return nil end
 local foam=f:FindFirstChild("Foam crest");local body=f:FindFirstChild("Swell body")
 if not foam or foam.Transparency>=1 then return nil end
 -- Sample after actual update; client refresh can be at most one mock frame behind.
 if math.abs(foam.Position.Z-w.z)>w.speed*.06+.15 then return nil end
 if math.abs(foam.Position.Y+foam.Size.Y/2-(6+w.height))>.01 then return nil end
 check(math.abs(foam.Size.X-w.span)<.01 and math.abs(foam.Size.Z-w.width)<.01,"exact crest span and swept depth")
 check(math.abs(foam.Position.X-w.x)<.1 and w.z>420,"actual southern wave relocated to new district, not old z1200")
 local n=0
 for _,x in ipairs(f:GetChildren()) do
  check(not x.CanCollide and not x.CanQuery and not x.CanTouch,"wave appearance no collision")
  if x.Transparency<1 then n+=1 end
 end
 if low then
  check(n==2 and math.abs(body.Position.Y+body.Size.Y/2-(6+w.height))<.01,"LowFX essential full collision silhouette")
 else check(n==4,"normal body, shoulder, foam and streak") end
 return w.id
end

local cozy=assert(workspace:FindFirstChild("CozyHarbor"))
local function cozyFootprint(tag)
 local count,overlap=0,0
 for _,pt in ipairs(cozy:GetDescendants()) do
  if pt:IsA("BasePart") and pt.Transparency<1 then
   count+=1
   local cf,sz=pt.CFrame,pt.Size
   local lo,hi,far,near=math.huge,-math.huge,-math.huge,math.huge
   for _,x in ipairs({-sz.X/2,sz.X/2}) do for _,y in ipairs({-sz.Y/2,sz.Y/2}) do for _,z in ipairs({-sz.Z/2,sz.Z/2}) do
    local v=(cf*CFrame.new(x,y,z)).Position
    lo=math.min(lo,v.X);hi=math.max(hi,v.X);near=math.min(near,v.Z);far=math.max(far,v.Z)
   end end end
   if lo<8 and hi>-8 and far>106 and near<124 then overlap+=1 end
   check(not pt.CanCollide and not pt.CanQuery and not pt.CanTouch,"Cozy cosmetic only")
  end
 end
 check(overlap==0,"no visible Cozy parts intersect new promenade "..tag)
 print("PASS Cozy new boardwalk clearance",tag,count,overlap)
end
cozyFootprint("NORMAL")
A.p:SetAttribute("LowFX",true);wait(1.2);cozyFootprint("LOWFX")
A.p:SetAttribute("LowFX",false);wait(1.2)
local cases={}
local endAt=clock+220
while clock<endAt do
 A.p:SetAttribute("LowFX",false)
 step(1/20)
 local id=visualWave(false)
 if id and not cases[id] then
  A.p:SetAttribute("LowFX",true)
  step(1/20)
  local other=visualWave(true)
  if other==id then cases[id]=true;print("PASS actual relocated wave",id,"normal and LowFX, z hub420");end
 end
 if cases.giant and cases.breaker and cases.tsunami then break end
end
check(cases.giant and cases.breaker and cases.tsunami,"all three actual relocated visual wave classes")
A.p:SetAttribute("LowFX",false)
walk(A,-5.5,121)
wait(.2)
check(Transit.zone(A.p)=="starter","physical reverse crossing after visual sampling")
check(not workspace:FindFirstChild("LocalOuterRescue") and not workspace:FindFirstChild("LocalLargeWaveScalePreview"),"outer visual folders cleaned on actual walk home")
check(findText(A.p.PlayerGui.Lookout,"Outer Harbor boardwalk"),"actual starter boardwalk HUD cue")
-- Real supported walk back near the promenade base; LowFX restored and animated details checked.
walk(A,0,108);wait(2);cozyFootprint("NEAR")
local solidCount=0
for part,cf in pairs(supports) do check(part.CFrame==cf and part.CanCollide and part.Anchored,"all actual collision support transforms unchanged under combined graphics");solidCount+=1 end
print("PASS all",solidCount,"authoritative support transforms unchanged during full visual use")
print("PASS final Harbor District actual linked zone, visible bank/UI, six event weather script, bright sky, both eggs and three visual wave classes")
