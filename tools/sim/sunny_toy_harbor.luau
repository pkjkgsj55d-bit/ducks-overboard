-- Actual generated static Harbor plus runtime Outer; local scenic shells.
VERBOSE=false
local harbor=Instance.new("Model");harbor.Name="Harbor";harbor.Parent=workspace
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
local M=require("./MapExpansionPolicy")
for _,n in ipairs({"MapExpansionPolicy","ScenicBoundaryPolicy"}) do
 if not Rep.Shared:FindFirstChild(n) then local m=Instance.new("Folder");m.Name=n;m.Parent=Rep.Shared;raw[m].mod=n end
end
runScript("MapExpansion",{});runScript("ScenicBoundary",{})
local function advance(s)for _=1,math.ceil(s*20) do step(.05) end end
advance(3)
local ex=assert(workspace:FindFirstChild("MapExpansionPreview"))
local boundary=assert(workspace:FindFirstChild("BrightCoastalBoundary"))
assert(boundary:GetAttribute("DecorativeParts")==168)
local rounded=0
for _,q in ipairs(boundary.main1:GetDescendants()) do if q:IsA("BasePart") and q.Shape==Enum.PartType.Ball then rounded+=1 end end
assert(rounded>=48,"new round clay horizon actual")
local p,r,h=addPlayer("SunnyToy",844,390,2);p:SetAttribute("MapZone","starter")
local localArt=runScript("SunnyHarborShapes",{player=p})
local folder=assert(workspace:FindFirstChild("SunnyToyShoreShells"))
local peak,lowPeak=0,0
local function checkArt(id,low)
 local model=if id then folder:FindFirstChild(id) else nil
 if id then assert(model,"missing actual shoreline model "..id) end
 local count,cliff,foam=0,0,0
 for _,q in ipairs(folder:GetDescendants()) do
  if not q:IsA("BasePart") then continue end
  count+=1;assert(q.Anchored and not q.CanCollide and not q.CanQuery and not q.CanTouch and not q.CastShadow)
  assert(q:FindFirstChildOfClass("SpecialMesh"))
  if q.Name=="Clay cloud skirt" then
   cliff+=1;assert(q.Position.Y+q.Size.Y/2<=5.35,"decorative clay looks like extra floor")
  elseif q.Name=="Foam cloud edge" then
   foam+=1;assert(q.Position.Y+q.Size.Y/2<3.2,"waterline foam only")
  else error("unexpected art") end
 end
 if low then assert(foam==0 and count<=30 and #folder:GetChildren()<=2);lowPeak=math.max(lowPeak,count)
 else assert(count<=240 and #folder:GetChildren()<=5);peak=math.max(peak,count) end
 if id then assert(cliff>0,"no actual rounded forms");if not low then assert(foam==cliff,"matched foam") end end
end
local function move(zone,x,z,id)
 p:SetAttribute("MapZone",zone);r.CFrame=CFrame.new(x,9,z);advance(.7);checkArt(id,false)
end
for _,name in ipairs({"spawn","eggs","portals"}) do local a=M.Hub[name];move("starter",a.x,a.z,name) end
move("starter",0,0,"rescue_bank")
for i,d in ipairs({{0,-1},{1,0},{0,1},{-1,0}}) do move("starter",d[1]*94,d[2]*94,"beach_"..i) end
for _,a in ipairs(M.RescueCells.StarterCells) do
    p:SetAttribute("MapZone","starter");r.CFrame=CFrame.new(a.x,9,a.z);advance(.7)
    assert(not folder:FindFirstChild(a.id),"retired field shoreline art")
end
for _,a in ipairs(M.Zones.outer.islands) do move("outer",a.x,a.z,a.id) end
move("outer",0,M.Link.plazaZ,"arrival_plaza")
p:SetAttribute("LowFX",true);advance(.7);checkArt("arrival_plaza",true)
p:SetAttribute("LowFX",false);advance(.7);checkArt("arrival_plaza",false)
local actual=ex.outer.LinkedHarborPromenade:FindFirstChild("Walkable arrival plaza")
actual.Parent=nil;advance(.7);assert(not folder:FindFirstChild("arrival_plaza"))
actual.Parent=ex.outer.LinkedHarborPromenade;advance(.7);assert(folder:FindFirstChild("arrival_plaza"))
local g=Instance.new("ScreenGui");g.Name="PortalTravel";g.Parent=p.PlayerGui;advance(.7);assert(#folder:GetChildren()==0);g:Destroy();advance(.7)
p:SetAttribute("SecretObbyActive",true);advance(.7);assert(#folder:GetChildren()==0);p:SetAttribute("SecretObbyActive",false)
h.Health=0;advance(.7);assert(#folder:GetChildren()==0);h.Health=100
p:SetAttribute("MapZone","stormglass");advance(.7);assert(#folder:GetChildren()==0)
p:SetAttribute("MapZone","starter");r.CFrame=CFrame.new(0,9,-192);advance(.7);assert(#folder:GetChildren()>0)
local ref=folder:FindFirstChild("spawn");advance(2);assert(folder:FindFirstChild("spawn")==ref,"no steady rebuild")
localArt.Destroying:Fire();advance(.7);assert(not workspace:FindFirstChild("SunnyToyShoreShells"))
print("PASS retained Starter and all Outer shore regions, coast shell budget Normal",peak,"LowFX",lowPeak,"rounded horizon",rounded,"stream/lifecycle/physical separation")
