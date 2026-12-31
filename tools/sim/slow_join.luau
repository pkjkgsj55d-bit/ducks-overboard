-- Joining on a slow connection: our scripts start before the map has arrived. They must still find all of it.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do local i=Instance.new(n[1]) i.Name=n[2] i.Parent=svcget("Lighting") end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do if not groups[h[1]] then local g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end end
local function arrive() for _,h in HARBOR do
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.Parent=groups[h[1]] end end
local moved=0 local bulk=methods.BulkMoveTo methods.BulkMoveTo=function(w,p,c,m) for _,x in ipairs(p) do if x:IsDescendantOf(harbor) then moved+=1 end end return bulk(w,p,c,m) end
runScript("Dock",{}) step(1/30)
local p=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for _=1,5 do step(1/30) end
local ctx={player=p} MAPREADY=false
for _,n in {"Lookout","Ambience","Beacon","Cozy"} do runScript(n,ctx) end
for _=1,30 do step(1/30) end
arrive() MAPREADY=true moved=0
for _=1,60 do step(1/30) end
local lamps=0 local cozy=workspace:FindFirstChild("CozyHarbor") if cozy then for _,x in ipairs(cozy:GetDescendants()) do if x.ClassName=="PointLight" then lamps+=1 end end end
local grime=0 for _,x in ipairs(groups.Lighthouse:GetDescendants()) do if x.Name:match("^Lantern") and x.Material==Enum.Material.Glass then grime+=1 end end
print("moving map parts",moved//40,"cozy lamps",lamps,"dark lantern parts",grime)
check(moved>1000,"boats, palms and buoys never move") check(lamps>4,"no lanterns on the piers") check(grime>0,"the lighthouse starts already repaired")
print("OK")
