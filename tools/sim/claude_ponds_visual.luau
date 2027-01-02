VERBOSE=false
local M=require("./MapExpansionPolicy")
runScript("MapExpansion",{})
for _=1,90 do step(1/30) end
local p,r,humanoid=addPlayer("PondArt",844,390,2)
local ctx={player=p}
local scriptRef=runScript("Ponds",ctx)
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
local folder=assert(workspace:FindFirstChild("Ponds"))
local function parts(model)
 local out={}
 for _,q in ipairs(model:GetDescendants()) do if q:IsA("BasePart") then table.insert(out,q) end end
 return out
end
local static={}
local expanded=assert(workspace:FindFirstChild("MapExpansionPreview"))
local zoneParts={}
for _,id in ipairs({"outer","stormglass","embervault","aurora"}) do
 zoneParts[id]={}
 for _,part in ipairs(parts(assert(expanded:FindFirstChild(id)))) do
  if part.CanCollide and part.CanQuery then table.insert(zoneParts[id],{inv=part.CFrame:Inverse(),size=part.Size,cylinder=part.Shape==Enum.PartType.Cylinder,name=part.Name}) end
 end
end
for _,h in ipairs(HARBOR) do
 if h[10] and h[11] then
  local cf=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
  table.insert(static,{cf=cf,inv=cf:Inverse(),size=Vector3.new(unpack(h[4])),cylinder=h[8]=="Cylinder",name=h[2]})
 end
end
local function outOfSupport(zone,x,z)
 assert(not M.onWalkable(zone,x,z),"pond on policy support")
 for _,a in ipairs(if zone=="starter" then static else zoneParts[zone]) do
  local q=a.inv*CFrame.new(x,6,z);local s=a.size
  local hit=if a.cylinder then math.abs(q.X)<=s.X/2+.01 and (q.Y/(s.Y/2))^2+(q.Z/(s.Z/2))^2<=1.0001 else math.abs(q.X)<=s.X/2+.01 and math.abs(q.Y)<=s.Y/2+.01 and math.abs(q.Z)<=s.Z/2+.01
  assert(not hit,"pool intersects generated static support "..a.name)
 end
end
local positions={
 {"starter",62,-228},{"starter",-62,-228},{"starter",76,-34},{"starter",-80,-34},
 {"outer",55,475},{"outer",-55,365},{"stormglass",1764,1284},{"stormglass",1596,1116},
 {"embervault",4884,1284},{"embervault",4716,1116},{"aurora",7984,1284},{"aurora",7816,1116},
}
local peak=0
for _,q in ipairs(positions) do
 p:SetAttribute("MapZone",q[1]);r.CFrame=CFrame.new(q[2],9,q[3]);advance(.3)
 local models=folder:GetChildren();assert(#models>=1 and #models<=2,"pool count")
 local selected=nil
 for _,model in ipairs(models) do
  if model:GetAttribute("PoolX")==q[2] and model:GetAttribute("PoolZ")==q[3] then selected=model end
 end
 assert(selected,"missing authored pool at "..q[1]..":"..q[2]..","..q[3])
 for dx=-12,12,2 do for dz=-12,12,2 do outOfSupport(q[1],q[2]+dx,q[3]+dz) end end
 local list=parts(folder);peak=math.max(peak,#list)
 assert(#list<=150)
 for _,part in ipairs(list) do assert(part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch) end
 local animal=parts(selected)[1];local before=animal.CFrame;advance(1)
 assert((before.Position-animal.Position).Magnitude>.01,"no animal motion")
end
p:SetAttribute("MapZone","starter");r.CFrame=CFrame.new(0,9,-228);advance(.2);assert(#folder:GetChildren()==2);assert(#parts(folder)==140);peak=math.max(peak,#parts(folder))
p:SetAttribute("LowFX",true);advance(.2);assert(#folder:GetChildren()==0)
p:SetAttribute("LowFX",false);advance(.2);assert(#folder:GetChildren()>0)
p:SetAttribute("SecretObbyActive",true);advance(.2);assert(#folder:GetChildren()==0)
p:SetAttribute("SecretObbyActive",false);advance(.2);assert(#folder:GetChildren()>0)
local loading=Instance.new("ScreenGui");loading.Name="PortalTravel";loading.Parent=p.PlayerGui;advance(.2);assert(#folder:GetChildren()==0)
loading:Destroy();advance(.2);assert(#folder:GetChildren()>0)
humanoid.Health=0;advance(.2);assert(#folder:GetChildren()==0)
humanoid.Health=100;advance(.2);assert(#folder:GetChildren()>0)
r.CFrame=CFrame.new(300,9,58);advance(.2);assert(#folder:GetChildren()==0)
scriptRef.Destroying:Fire();advance(.2);assert(not workspace:FindFirstChild("Ponds"))
print("PASS 12 actual pool locations; generated starter and expanded support clear; no collisions; peak parts "..peak.."; zone/LowFX/obby/loading/far cleanup")
