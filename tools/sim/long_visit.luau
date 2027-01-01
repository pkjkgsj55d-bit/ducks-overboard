-- A long visit with friends coming and going. Nothing may pile up.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do local i=Instance.new(n[1]) i.Name=n[2] i.Parent=svcget("Lighting") end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do if not groups[h[1]] then local g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end end
local function arrive() for _,h in HARBOR do
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.CanCollide=h[10] p.CanQuery=h[11] p.CanTouch=h[12] p.Anchored=h[13] p.Parent=groups[h[1]] end end
arrive()
if not shared:FindFirstChild("SkyLanterns") then local h=make("Folder") h.Name="SkyLanterns" h.Parent=shared data[h].mod="SkyLanterns" end
runScript("WorldEventsServer",{})
runScript("Dock",{}) step(1/30)
local p,r=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for _=1,5 do step(1/30) end
local camera=Instance.new("Camera"); camera.CameraType=Enum.CameraType.Custom; camera.CFrame=CFrame.new(0,12,12); raw[workspace].p.CurrentCamera=camera
local ctx={player=p} for _,n in {"Lookout","Sky","Cozy","Ambience","Wildlife","Beaches","SkyLanternsClient","Beacon","Scenery","WorldEventsClient"} do if SRC[n] then runScript(n,ctx) end end
local function count() local n=0 for _,o in ipairs({workspace,svcget("Lighting"),p.PlayerGui}) do n+=#o:GetDescendants() end return n end
local function play(sec) for i=1,sec*20 do local a=i/20*.11 local out=22+34*math.abs(math.sin(a*.7)) r.CFrame=CFrame.new(0,9,-math.min(out,60)) step(1/20) end end
play(30) local first,mem=nil,nil
for visit=1,5 do
 local f,fr=addPlayer("F"..visit,844,332,2) Players.PlayerAdded:Fire(f) for _=1,10 do fr.CFrame=CFrame.new(4,9,-20) step(1/20) end
 play(50) Players.PlayerRemoving:Fire(f) if f.Character then f.Character:Destroy() end f:Destroy() play(5)
 local n=count() if visit==2 then first=n end
 print(visit,"instances",n,"queue",#queue,"memKB",math.floor(collectgarbage("count")))
end
check(count()<first*1.1+20,"instances pile up") check(#queue<30,"waiting tasks pile up") print("OK")
