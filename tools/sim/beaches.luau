-- Each beach has its own things on it, on the sand, out of the way, and only while someone is near.
VERBOSE=false math.randomseed(SEED)
local function check(ok,why) if not ok then error("SIM FAILED: "..why,0) end end
for _,n in {{"Atmosphere","CoastalAtmosphere"},{"ColorCorrectionEffect","IslandGrade"},{"SunRaysEffect","LateSun"}} do local i=Instance.new(n[1]) i.Name=n[2] i.Parent=svcget("Lighting") end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.Parent=g end
runScript("Dock",{}) step(1/30)
local p,r=addPlayer("P",844,332,2) Players.PlayerAdded:Fire(p) for _=1,5 do step(1/30) end
runScript("Beaches",{player=p})
local C=loadstring(SRC.Config)() local root=workspace.Beaches
local function stay(x,z,sec) for _=1,sec*30 do r.CFrame=CFrame.new(x,9,z) step(1/30) end end
local function solid(m) local o={} for _,x in ipairs(m:GetDescendants()) do if x:IsA("BasePart") then table.insert(o,x) end end return o end
stay(0,0,1) check(#root:GetChildren()==0,"beaches drawn from the round deck: "..#root:GetChildren())
stay(0,0,1) for _,at in ipairs({{47,47},{-47,47},{-50,-44},{66,66}}) do stay(at[1],at[2],1) check(#root:GetChildren()<=1,"two beaches at once") end
for i,lane in ipairs(C.Lanes) do
 stay(lane.x*92,lane.z*92,1) check(#root:GetChildren()==1 and root:GetChildren()[1].Name==lane.name.."Beach","wrong beach for "..lane.name)
 local m=root:GetChildren()[1] local flowers=m:FindFirstChild("Flowers") local all=solid(m)
 if lane.name=="Lilac" then
  local function box(q)
   local lo,hi=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
   local radial=0
   for _,a in ipairs({-1,1}) do for _,b in ipairs({-1,1}) do for _,c in ipairs({-1,1}) do
    local p=(q.CFrame*CFrame.new(a*q.Size.X/2,b*q.Size.Y/2,c*q.Size.Z/2)).Position
    radial=math.max(radial,math.sqrt(p.X^2+(p.Z-94)^2))
    lo=Vector3.new(math.min(lo.X,p.X),math.min(lo.Y,p.Y),math.min(lo.Z,p.Z));hi=Vector3.new(math.max(hi.X,p.X),math.max(hi.Y,p.Y),math.max(hi.Z,p.Z))
   end end end
   return {lo=lo,hi=hi,radial=radial}
  end
  local function distance(a,b)
   local dx=math.max(a.lo.X-b.hi.X,b.lo.X-a.hi.X,0);local dz=math.max(a.lo.Z-b.hi.Z,b.lo.Z-a.hi.Z,0)
   return math.sqrt(dx*dx+dz*dz)
  end
  local function overlap(a,b) return a.lo.X<b.hi.X and a.hi.X>b.lo.X and a.lo.Y<b.hi.Y and a.hi.Y>b.lo.Y and a.lo.Z<b.hi.Z and a.hi.Z>b.lo.Z end
  local features,static={},{}
  local minX,maxRad,nearest,gap=math.huge,0,math.huge,math.huge
  for _,q in ipairs(all) do if not q:IsDescendantOf(flowers) then
   table.insert(features,box(q));minX=math.min(minX,features[#features].lo.X);maxRad=math.max(maxRad,features[#features].radial)
  end end
  local support=groups.Lilac:FindFirstChild("Beach_085")
  check(support and support.Size.Y==34 and support.Position.Z==94 and support.Position.Y+support.Size.X/2==6,"actual Y6 beach support")
  check(#features==16 and minX>6.95 and maxRad<17,"original easel composition, visual corridor or dry support")
  for _,q in ipairs(solid(groups.Lilac)) do local b=box(q);if b.hi.Y>6.35 and b.lo.Y<10 and b.lo.Z<114 and b.hi.Z>76 then table.insert(static,b) end end
  for _,a in ipairs(features) do for _,b in ipairs(static) do check(not overlap(a,b),"easel static collision");gap=math.min(gap,distance(a,b)) end end
  for _=1,240 do
   r.CFrame=CFrame.new(lane.x*92,9,lane.z*92);step(1/30)
   for _,q in ipairs(all) do
    local pos=q.Position
    for _,site in ipairs(C.Spots) do nearest=math.min(nearest,math.sqrt((site.x-pos.X)^2+(site.z-pos.Z)^2)) end
    if q:IsDescendantOf(flowers) then local b=box(q);for _,a in ipairs(features) do check(not overlap(a,b),"easel flower collision");gap=math.min(gap,distance(a,b)) end end
   end
  end
  check(#static>0 and gap>.5 and nearest>5,"dynamic old site buffer and authored art clearance")
  print("EASEL PROOF",#features,minX,maxRad,nearest,gap)
 end
 local before={} for _,x in ipairs(all) do before[x]=x.Position
  check(x.Anchored and not x.CanCollide and not x.CanQuery and not x.CanTouch,"in the way")
  local on,along,side=C.locate(x.Position.X,x.Position.Z) check(on==i and math.sqrt((along-94)^2+side^2)<17 and x.Position.Y>5.9,lane.name.." part off the sand "..along.." "..side) check(side>5,"blocks the path "..side)
  for _,s in ipairs(C.Spots) do check(math.sqrt((s.x-x.Position.X)^2+(s.z-x.Position.Z)^2)>5,"covers a duck spot") end end
 stay(lane.x*92,lane.z*92,1) local moved,far=0,0 for x,was in pairs(before) do local d=(x.Position-was).Magnitude if d>.001 then moved+=1 end if x:IsDescendantOf(flowers) and #solid(flowers)==60 then far=math.max(far,d) end end
 check(moved>=55 and far<.8,"flowers move "..moved.." by "..far) print(lane.name,"parts",#all,"moving",moved)
 if lane.name=="Honey" then local bees={} for _,x in ipairs(all) do if math.abs(x.Size.Z-.42)<.001 then table.insert(bees,x) end end check(#bees==3,"bees "..#bees)
  local bark={} for _,x in ipairs(groups.Honey:GetChildren()) do if x.Name:match("^Bark") then table.insert(bark,x) end end local close=9
  for _=1,60*30 do r.CFrame=CFrame.new(92,9,0) step(1/30) for _,b in ipairs(bees) do for _,x in ipairs(bark) do if math.abs(b.Position.Y-x.Position.Y)<x.Size.X/2+.3 then close=math.min(close,math.sqrt((b.Position.X-x.Position.X)^2+(b.Position.Z-x.Position.Z)^2)-x.Size.Y/2) end end end end
  check(close>.5,"a bee flies through the palm "..close) print("bees clear the palm by",close) end
 p:SetAttribute("LowFX",true) stay(lane.x*92,lane.z*92,1) check(flowers.Parent==nil and #solid(m)>5,"light effects") p:SetAttribute("LowFX",false) stay(lane.x*92,lane.z*92,1) check(flowers.Parent==m,"flowers did not return")
end
stay(0,0,1) check(#root:GetChildren()==0,"a beach stayed behind")
print("OK")
