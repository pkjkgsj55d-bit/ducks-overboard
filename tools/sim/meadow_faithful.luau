-- Real generated starter cell decks and actual Meadow client.
VERBOSE=false
local function check(ok,why) assert(ok,why) end
local harbor=Instance.new("Model") harbor.Name="Harbor" harbor.Parent=workspace local groups={}
for _,h in HARBOR do local g=groups[h[1]] if not g then g=Instance.new("Model") g.Name=h[1] g.Parent=harbor groups[h[1]]=g end
 local p=Instance.new(h[3]) p.Name=h[2] p.Size=Vector3.new(unpack(h[4])) p.CFrame=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
 p.Color=Color3.new(unpack(h[6])) p.Material=Enum.Material[h[7]] if h[3]=="Part" then p.Shape=Enum.PartType[h[8]] end p.Transparency=h[9] p.CanCollide=h[10] p.CanQuery=h[11] p.CanTouch=h[12] p.Anchored=h[13] p.Parent=g end

local L=require("./RescueCellLayout")
local Secrets=require("./Secrets")
local p,r,body=addPlayer("MeadowReview",844,390,2)
p:SetAttribute("MapZone","starter")
local scriptRef=runScript("Meadow",{player=p})
local function wait(s) for _=1,math.ceil(s*20) do step(.05) end end
local function count()
 local f=workspace:FindFirstChild("Meadow")
 if not f then return 0,0 end
 local total,fields=0,#f:GetChildren()
 for _,q in ipairs(f:GetDescendants()) do if q:IsA("BasePart") then total+=1 end end
 check(fields<=2 and total<=220,"visible meadow budget")
 return total,fields
end
local function move(x,z) r.CFrame=CFrame.new(x,9,z) wait(.65) end
local function verify(cell)
 local f=assert(workspace:FindFirstChild("Meadow"))
 local own=assert(f:FindFirstChild(cell.id),"missing actual field")
 local house,cap=own:FindFirstChild("HouseBody"),own:FindFirstChild("MushroomCap")
 check(house and cap and own:FindFirstChild("TallFlowerStem") and own:FindFirstChild("PinwheelPost"),"missing B field silhouette in "..cell.id)
 print("MEADOW_PLAN",cell.id,cell.x,cell.z,house.Position.X,house.Position.Z,cap.Position.X,cap.Position.Z)
 for _,q in own:GetDescendants() do if q:IsA("BasePart") then
  check(q.Anchored and not q.CanCollide and not q.CanTouch and not q.CanQuery and not q.CastShadow,"nonphysical art")
  local cf,s=q.CFrame,q.Size
  local minX,maxX,minZ,maxZ=math.huge,-math.huge,math.huge,-math.huge
  for _,x in {-s.X/2,s.X/2} do for _,y in {-s.Y/2,s.Y/2} do for _,z in {-s.Z/2,s.Z/2} do
   local v=(cf*CFrame.new(x,y,z)).Position
   minX,maxX,minZ,maxZ=math.min(minX,v.X),math.max(maxX,v.X),math.min(minZ,v.Z),math.max(maxZ,v.Z)
   check(math.abs(v.X-cell.x)<49 and math.abs(v.Z-cell.z)<49,"outside actual deck")
   check(not cell.near or v.Z>=-135,"visible route plume over vista")
   check(math.abs(v.X-cell.x)>5.5 and math.abs(v.Z-cell.z)>5.5 and math.abs(v.Z)>17,"cross/bridge clearance")
  end end end
  local function distance(x,z)
   return math.sqrt(math.max(0,minX-x,x-maxX)^2+math.max(0,minZ-z,z-maxZ)^2)
  end
  check(distance(cell.x,cell.z)>L.bankR,"bank covered")
  for _,spot in L.starterSpots(cell) do check(distance(spot.x,spot.z)>2,("pickup hidden %s %s at %.1f %.1f %.2f"):format(cell.id,q.Name,spot.x,spot.z,distance(spot.x,spot.z))) end
  for _,spot in Secrets.List do if spot.zone=="starter" then check(distance(spot.x,spot.z)>Secrets.Reach,"secret hidden") end end
  -- The source footprint is known; compare elevated authored landmarks too.
  for _,a in HARBOR do
   if a[1]=="StarterRescueExpanse" or a[1]=="GrandRescueCoast" then
    local cx,cy,cz=a[5][1],a[5][2],a[5][3]
    if cy>6.4 and cy<20 and not a[2]:match("Walkable") then
      check(distance(cx,cz)>1.3,"meadow on authored route prop "..a[2])
    end
   end
  end
 end end
end
local total=0
for _,cell in L.StarterCells do move(cell.x,cell.z) verify(cell) total=math.max(total,count()) end
local cell=L.StarterCells[5]; move(cell.x,cell.z)
local normal=count()
p:SetAttribute("LowFX",true) wait(.5) check(count()<normal,"LowFX no petal reduction")
p:SetAttribute("LowFX",false) wait(.5) check(count()==normal,"restore petals")
local support=groups.StarterRescueExpanse
local source=nil
for _,a in support:GetChildren() do if a.Name:match("^RescueCell5Walkable_%d+$") then source=a end end
check(source,"generated source deck")
source.Parent=nil wait(.5)
local f=workspace:FindFirstChild("Meadow") check(not f or not f:FindFirstChild(cell.id),"streamed absent field visible")
source.Parent=support wait(.5) verify(cell)
p:SetAttribute("SecretObbyActive",true) wait(.5) check(count()==0,"obby leaked art")
p:SetAttribute("SecretObbyActive",false) wait(.5) verify(cell)
p:SetAttribute("MapZone","outer") wait(.5) check(count()==0,"portal leaked art")
p:SetAttribute("MapZone","starter") wait(.5) verify(cell)
body.Health=0 wait(.5) check(count()==0,"death leaked art")
body.Health=100 wait(.5) verify(cell)
scriptRef.Destroying:Fire() wait(.5) check(count()==0,"teardown leaked art")
print("PASS eight actual meadow fields, max visible",total,"normal near Honey",normal,"stream/LowFX/zone/clearance")
