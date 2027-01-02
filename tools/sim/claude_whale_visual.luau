VERBOSE=false
local Map=require("./MapExpansionPolicy")
local Landscape=require("./Landscape")
runScript("MapExpansion",{})
for _=1,90 do step(1/30) end
local p,r,hum=addPlayer("WhaleArt",844,390,2)
p:SetAttribute("MapZone","starter")
local scriptRef=runScript("Whale",{player=p})
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
local static={}
local function bounds(cf,size)
 local x,z=0,0
 for _,a in ipairs({-1,1}) do for _,b in ipairs({-1,1}) do for _,c in ipairs({-1,1}) do
  local v=cf:VectorToWorldSpace(Vector3.new(a*size.X/2,b*size.Y/2,c*size.Z/2))
  x=math.max(x,math.abs(v.X));z=math.max(z,math.abs(v.Z))
 end end end
 return x,z
end
for _,h in ipairs(HARBOR) do
 if h[10] and h[11] then
  local cf=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
  local size=Vector3.new(unpack(h[4]))
  if cf.Z < -175 and cf.Y+size.Y/2>=5 then local a,b=bounds(cf,size);table.insert(static,{x=cf.X,z=cf.Z,hx=a,hz=b,name=h[2]}) end
 end
end
local outer={}
local ex=assert(workspace:FindFirstChild("MapExpansionPreview"))
for _,q in ipairs(assert(ex:FindFirstChild("outer")):GetDescendants()) do
 if q:IsA("BasePart") and q.CanCollide and q.CanQuery and q.Position.Y+q.Size.Y/2>=5 then
  local a,b=bounds(q.CFrame,q.Size);table.insert(outer,{x=q.Position.X,z=q.Position.Z,hx=a,hz=b,name=q.Name,cylinder=q.Shape==Enum.PartType.Cylinder,r=q.Size.Y/2})
 end
end
local ponds={starter={{62,-228},{-62,-228},{76,-34},{-80,-34}},outer={{55,475},{-55,365}}}
local samples=0;local peak=0;local apex=0
local function check(zone)
 local folder=workspace:FindFirstChild("Whale");if not folder then return end
 local n=0
 for _,q in ipairs(folder:GetDescendants()) do
  if not q:IsA("BasePart") then continue end
  n+=1;assert(q.Anchored and not q.CanCollide and not q.CanTouch and not q.CanQuery and not q.CastShadow)
  if q.Position.Y< -30 then continue end -- hidden effect pool
  local hx,hz=bounds(q.CFrame,q.Size)
  if q.Position.Y>apex then apex=q.Position.Y end
  local x,z=q.Position.X,q.Position.Z
  for _,a in ipairs(ponds[zone]) do assert(math.abs(x-a[1])>hx+12 or math.abs(z-a[2])>hz+12,"overlaps independent pool") end
  for dx=-1,1 do for dz=-1,1 do
   local a,b=x+dx*hx,z+dz*hz
   assert(not Map.onWalkable(zone,a,b),"whale overlaps walkable "..zone.." "..a..","..b)
   assert(Landscape.height(a,b)<3.2,"whale overlaps scenery island "..zone.." "..a..","..b)
  end end
  if zone=="starter" then
   for _,a in ipairs(static) do assert(math.abs(x-a.x)>hx+a.hx or math.abs(z-a.z)>hz+a.hz,"whale overlaps generated "..a.name) end
  else
   for _,a in ipairs(outer) do
    if a.cylinder then
     local dx,dz=math.max(0,math.abs(x-a.x)-hx),math.max(0,math.abs(z-a.z)-hz)
     assert(dx*dx+dz*dz>a.r*a.r,"whale overlaps expanded disc "..a.name)
    else assert(math.abs(x-a.x)>hx+a.hx or math.abs(z-a.z)>hz+a.hz,"whale overlaps expanded "..a.name) end
   end
  end
 end
 peak=math.max(peak,n);assert(n<=90);samples+=1
end
for _,zone in ipairs({"starter","outer"}) do
 p:SetAttribute("MapZone",zone);r.CFrame=if zone=="starter" then CFrame.new(0,9,-192) else CFrame.new(0,9,850)
 for _=1,600 do advance(.25);check(zone) end
end
assert(samples>=600 and apex>18,"no genuine surfacing and leap")
p:SetAttribute("MapZone","starter");r.CFrame=CFrame.new(0,9,-192)
for _=1,75 do advance(1);if workspace:FindFirstChild("Whale") then break end end
assert(workspace:FindFirstChild("Whale"))
p:SetAttribute("LowFX",true);advance(.1);assert(not workspace:FindFirstChild("Whale"));p:SetAttribute("LowFX",false);advance(.1);assert(workspace:FindFirstChild("Whale"))
local g=Instance.new("ScreenGui");g.Name="PortalTravel";g.Parent=p.PlayerGui;advance(.1);assert(not workspace:FindFirstChild("Whale"));g:Destroy();advance(.1);assert(workspace:FindFirstChild("Whale"))
hum.Health=0;advance(.1);assert(not workspace:FindFirstChild("Whale"));hum.Health=100;advance(.1);assert(workspace:FindFirstChild("Whale"))
p:SetAttribute("SecretObbyActive",true);advance(.1);assert(not workspace:FindFirstChild("Whale"));p:SetAttribute("SecretObbyActive",false);advance(.1);assert(workspace:FindFirstChild("Whale"))
r.CFrame=CFrame.new(1000,9,-192);advance(.1);assert(not workspace:FindFirstChild("Whale"));r.CFrame=CFrame.new(0,9,-192);advance(.1);assert(workspace:FindFirstChild("Whale"))
p:SetAttribute("MapZone","stormglass");advance(.1);assert(not workspace:FindFirstChild("Whale"))
scriptRef.Destroying:Fire();advance(.1);assert(not workspace:FindFirstChild("Whale"))
print("PASS Whale actual sampled poses "..samples.." peak parts "..peak.." apex "..math.floor(apex).." generated geometry, terrain and lifecycle")
