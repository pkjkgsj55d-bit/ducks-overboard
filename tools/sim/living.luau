-- Blinking, head turns, plants and wildlife on the built harbor. Checks that things move, come back and stay in place, not looks.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do local i=Instance.new(n[1]) i.Name=n[2] i.Parent=svcget("Lighting") end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.CanCollide=h[10] p.CanQuery=h[11] p.CanTouch=h[12] p.Anchored=h[13] p.Parent=g end
local palm=Instance.new("Model") palm.Name="Bush" for i=1,3 do local q=Instance.new("Part") q.Name="Leafy" q.Size=Vector3.new(1,1,1) q.CFrame=CFrame.new(30,6+i,30) q.Parent=palm end palm:SetAttribute("Sway",1) palm.Parent=harbor
-- Count bulk moves too, since animals are drawn that way.
local bulkParts=0 local realBulk=methods.BulkMoveTo methods.BulkMoveTo=function(w,p,c,m) bulkParts+=#p for i=1,#p do local x=c[i] check(x.X==x.X and x.Y==x.Y and x.Z==x.Z,"broken pose") end return realBulk(w,p,c,m) end
runScript("Dock",{}) step(1/30)
local p,r=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for i=1,5 do step(1/30) end
local ctx={player=p} for _,n in {"Lookout","Sky","Cozy","Ambience","Wildlife"} do runScript(n,ctx) end
local C=loadstring(SRC.Config)()
local function stay(x,z,sec,each) for _=1,sec*30 do r.CFrame=CFrame.new(x,9,z) step(1/30) if each then each() end end end
local surf,wild,cozy=workspace.LocalSurf,workspace.Wildlife,workspace.CozyHarbor
local function find(m,n) local o={} for _,x in ipairs(m:GetDescendants()) do if x.Name==n and x:IsA("BasePart") then table.insert(o,x) end end return o end
stay(0,0,2)
-- Watch the nearest waiting duck for a while.
local duck for _,m in ipairs(surf:GetChildren()) do if m.ClassName=="Model" and m.Name=="Sunny" then local e=find(m,"Eye") if #e==4 and math.abs(e[1].Position.X)<2 and e[1].Position.Z<0 and e[1].Position.Z>-32 then duck=m end end end
check(duck,"no starter duck")
local eyes=find(duck,"Eye") local body=duck:GetChildren()[1] local open=eyes[1].Size.Y
local shut,openAgain,turn,blinks,was=0,0,{lo=9,hi=-9},0,false
stay(0,-10,40,function() local now=eyes[1].Size.Y<open*.5 if now then shut+=1 if not was then blinks+=1 end elseif shut>0 then openAgain+=1 end was=now
 local d=eyes[1].Position.X-body.Position.X turn.lo=math.min(turn.lo,d) turn.hi=math.max(turn.hi,d) check((eyes[1].Position-body.Position).Magnitude<2.4,"head came off") end)
check(blinks>=8 and blinks<=30,"blinks in 40s: "..blinks) check(openAgain>shut*8,"eyes stay shut") check(turn.hi-turn.lo>.3,"head never turns")
print("duck blinks in 40s",blinks,"head swing",turn.hi-turn.lo)
stay(0,-75,2) check(eyes[1].Size.Y==open,"a far duck was left with shut eyes")
-- Plants, on this map and any map that sets Sway.
local frond=find(harbor.Poppy,"Frond_001")[1] or (function() for _,x in ipairs(harbor.Poppy:GetChildren()) do if x.Name:match("^Frond_") then return x end end end)()
local bush=palm:GetChildren()[3] local range={} local function track(k,x) local v=x.Position.X+x.Position.Z local q=range[k] or {v,v} range[k]={math.min(q[1],v),math.max(q[2],v)} end
local blade for _,x in ipairs(cozy.Poppy.SmallThings:GetChildren()) do if x.Size.X<.121 and x.Size.X>.119 and x.Position.Z<-70 then blade=x end end
stay(0,-84,20,function() track("frond",frond) track("bush",bush) track("grass",blade) end)
for _,k in {"frond","bush","grass"} do local d=range[k][2]-range[k][1] print(k,"moves",d) check(d>.03 and d<1.6,k.." moves "..d) end
-- Wildlife stays where it belongs.
local n=find(wild,"Critter") print("wildlife parts",#n) for _,x in ipairs(n) do check(x.Anchored and not x.CanCollide,"animal collides") end
local lanes=0 stay(0,-90,30,function() for i,x in ipairs(n) do if i<=5*10 then check(x.Position.Y>22,"gull too low") else local _,along,side=C.locate(x.Position.X,x.Position.Z) check(along>70 and along<115 and side<22,"animal left its beach") check(x.Position.Y>5.9 and x.Position.Y<11,"animal height "..x.Position.Y) end end end)
p:SetAttribute("LowFX",true) stay(0,-10,1) check(wild.Parent==nil,"light effects keeps wildlife") p:SetAttribute("LowFX",false) stay(0,-10,1) check(wild.Parent==workspace,"wildlife did not return")
bulkParts=0 pivots=0 local from=clock stay(0,-30,10) print("standing on a pier, parts moved per second",math.floor((bulkParts+pivots)/(clock-from)))
print("OK")
