-- Real sky, ocean, beach details and music scripts on the built harbor, plus the side-course gate. Checks errors, counts and rules, not looks.
-- With DUMP=true it prints every part so an outside renderer can draw the scene.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why) end end
for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do local i=Instance.new(n[1]) i.Name=n[2] i.Parent=svcget("Lighting") end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.Parent=g end
-- A stand-in course module with the same calls as the real one.
COURSE={away={}} SRC.SecretObbySession="return {bindHarbor=function(f) COURSE.ready=f end,shouldSuspendHarbor=function(p) return COURSE.away[p]==true end}"
SRC.Dock="script.Parent.SecretObbySession={__mod='SecretObbySession'}\n"..SRC.Dock
runScript("Dock",{}) step(1/30)
local p,r,hu=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for i=1,5 do step(1/30) end
local ctx={player=p} for _,n in {"Lookout","Sky","Beacon","Cozy","Music"} do runScript(n,ctx) end setSize(p.PlayerGui.Lookout,844,332)
local C=loadstring(SRC.Config)()
local function put(x,z,y) r.CFrame=CFrame.new(x,y or 9,z) step(1/30) end
local cozy=workspace:FindFirstChild("CozyHarbor") local function count(m) local n=0 for _,x in ipairs(m:GetDescendants()) do if x:IsA("BasePart") then n+=1 check(not x.CanCollide and x.Anchored,"detail collides") end end return n end
for i=1,40 do put(0,0) end print("cozy parts",count(cozy),"lights",(function() local n=0 for _,x in ipairs(cozy:GetDescendants()) do if x.ClassName=="PointLight" then n+=1 end end return n end)())
p:SetAttribute("LowFX",true) for i=1,60 do put(0,0) end print("with light effects",count(cozy)) p:SetAttribute("LowFX",false)
local dark={} while clock<620 do step(.5) local u=p:GetAttribute("Dusk") dark.lo=math.min(dark.lo or 1,u) dark.hi=math.max(dark.hi or 0,u) end check(dark.lo==0 and dark.hi==1,"full light cycle") print("dusk range",dark.lo,dark.hi)
-- The gate: closed with ducks, leaves the player alone while away, and comes back without a splash.
r.CFrame=CFrame.new(0,9,0) for i=1,30 do step(1/30) end check(COURSE.ready(p),"ready at home") while true do local d,eta=C.wave(clock,1) if not d and eta>8 then break end put(0,0) end
for z=0,-30,-.6 do put(0,z) end check(#p:GetAttribute("Flock")>0 and not COURSE.ready(p),"no course with ducks") for z=-30,0,.6 do put(0,z) end check(COURSE.ready(p),"ready after banking")
events={} COURSE.away[p]=true for i=1,60 do put(740,0,60) end check(r.Position.X==740,"left alone on the course") r.CFrame=CFrame.new(0,9,0) step(1/30) COURSE.away[p]=nil for i=1,20 do put(0,0) end
for _,e in ipairs(events) do check(e[1]~="Splash" and e[1]~="Wave","no splash on return") end print("course gate ok")
for z=0,-20,-.6 do put(0,z) end put(0,-60) for i=1,3 do step(1/30) end check(math.abs(r.Position.Z)<1,"harbor teleport check still works")
if DUMP then VIEW=function(tag,at,look,t) while clock<t do step(1/30) end print("VIEW\t"..tag) end
 local function col(c) return string.format("[%.3f,%.3f,%.3f]",c.R,c.G,c.B) end
 local function dump(tag) local o={} for _,x in ipairs(workspace:GetDescendants()) do if x:IsA("BasePart") and x.Size and x.Transparency<1 and x.Name~="HumanoidRootPart" and x.Name~="Head" then local c=x.CFrame local mesh=x:FindFirstChildOfClass("SpecialMesh")
  table.insert(o,string.format('{"p":[%.3f,%.3f,%.3f],"r":[%s],"s":[%.3f,%.3f,%.3f],"c":%s,"a":%.2f,"m":"%s","h":"%s"}',c.X,c.Y,c.Z,table.concat(c.r,","),x.Size.X,x.Size.Y,x.Size.Z,x.Color and col(x.Color) or "[.6,.6,.6]",x.Transparency,x.Material.Name,if mesh then "Ball" elseif x.ClassName=="WedgePart" then "Wedge" else x.Shape.Name)) end end print("DUMP\t"..tag.."\t["..table.concat(o,",").."]") end
 p:SetAttribute("LowFX",false) while true do local d=C.wave(clock,1) if d and d<66 and d>62 then break end r.CFrame=CFrame.new(0,9,-44) step(1/30) raw[p].attr.Flock="1,2,3,4,5,6" end for i=1,20 do step(1/30) end dump("wave") end
print("OK")
