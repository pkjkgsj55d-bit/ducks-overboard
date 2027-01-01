-- Executes the actual builder and both local art modules, never a native renderer.
VERBOSE=false
for _,n in ipairs({"MapExpansionPolicy","Giants"}) do
 if SRC[n] then local m=Instance.new("Folder");m.Name=n;m.Parent=Rep.Shared;raw[m].mod=n end
end
local M=assert(loadstring(SRC.MapExpansionPolicy))()
local G=if SRC.Giants then assert(loadstring(SRC.Giants))() else nil
runScript("MapExpansion",{})
local function advance(s) for _=1,math.ceil(s*30) do step(1/30) end end
advance(3)
local root=assert(workspace:FindFirstChild("MapExpansionPreview"))
local p,r=addPlayer("LaterArt",844,390,2)
p:SetAttribute("MapZone","starter")
local ctx={player=p}
local giant=if G then runScript("GiantDucks",ctx) else nil
local aurora=if G then runScript("AuroraSky",ctx) else nil
local minClear=math.huge
local function round(n) return string.format("%.6f",n) end
local function row(zone,p)
 local cf=p.CFrame
 local shape=if p:FindFirstChildOfClass("SpecialMesh") then "Ball" else tostring(p.Shape):match("[^.]+$")
 local vals={zone,p.Name,shape,round(p.Transparency),round(p.Color.R),round(p.Color.G),round(p.Color.B),
 round(p.Size.X),round(p.Size.Y),round(p.Size.Z),round(cf.X),round(cf.Y),round(cf.Z)}
 for _,a in ipairs(cf.r) do table.insert(vals,round(a)) end
 print("ART\t"..table.concat(vals,"\t"))
 if p.CanCollide then print("SUPPORT\t"..zone.."\t"..p.Parent.Name.."\t"..p.Name.."\t"..table.concat(vals,"\t",8)) end
end
local function parts(model)
 local a={}
 if model then for _,q in ipairs(model:GetDescendants()) do if q:IsA("BasePart") then table.insert(a,q) end end end
 return a
end
local function checkArt(model,zone)
 local list=parts(model);assert(#list>12 and #list<=144,"bounded art")
 for _,q in ipairs(list) do
  assert(q.Anchored and not q.CanCollide and not q.CanQuery and not q.CanTouch,"cosmetic only")
  local cf,sz=q.CFrame,q.Size
  local ex,ez=0,0
  for _,x in ipairs({-1,1}) do for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
   local v=cf:VectorToWorldSpace(Vector3.new(sz.X*x/2,sz.Y*y/2,sz.Z*z/2));ex=math.max(ex,math.abs(v.X));ez=math.max(ez,math.abs(v.Z))
  end end end
  for _,k in ipairs(zone.islands) do
   local dx=math.max(0,math.abs(cf.X-k.x)-ex);local dz=math.max(0,math.abs(cf.Z-k.z)-ez)
   local d=math.sqrt(dx*dx+dz*dz)-k.r
   minClear=math.min(d,minClear);assert(d>3,"offshore art overlaps authored island "..k.id)
  end
  for _,b in ipairs(zone.bridges) do
   local dx=math.abs(cf.X-b.x)-ex-b.w/2;local dz=math.abs(cf.Z-b.z)-ez-b.d/2
   assert(dx>3 or dz>3,"offshore art overlaps authored bridge")
  end
 end
 return list
end
local function sig(list)
 local s={}
 for _,q in ipairs(list) do table.insert(s,tostring(q.CFrame.X)..":"..tostring(q.CFrame.Y)..":"..tostring(q.CFrame.Z)..":"..tostring(q.Size.X)) end
 return table.concat(s,";")
end
assert(not workspace:FindFirstChild("Giant duck") and not workspace:FindFirstChild("Aurora sky"))
for _,id in ipairs({"stormglass","embervault","aurora"}) do
 local zone=M.Zones[id]
 p:SetAttribute("MapZone",id);r.CFrame=CFrame.new(zone.x,9,zone.z);advance(.25)
 local gm=workspace:FindFirstChild("Giant duck")
 local am=workspace:FindFirstChild("Aurora sky")
 if G then
  assert(gm and ((id=="aurora")== (am~=nil)),"zone partition")
  for n=1,8 do checkArt(gm,zone);if am then checkArt(am,zone) end;advance(.27) end
  p:SetAttribute("LowFX",true);advance(.1)
  local gl=checkArt(gm,zone);local al=if am then checkArt(am,zone) else {}
  local frozen=sig(gl)..sig(al);local b=bulk or 0
  advance(.7);assert(sig(gl)..sig(al)==frozen and (bulk or 0)==b,"LowFX static")
  p:SetAttribute("LowFX",false);advance(.3)
  assert(sig(gl)..sig(al)~=frozen,"Normal resumes")
  p:SetAttribute("LowFX",true);advance(.1);assert(sig(gl)..sig(al)==frozen,"deterministic LowFX pose")
  for _,q in ipairs(gl) do row(id,q) end
  for _,q in ipairs(al) do row(id,q) end
  p:SetAttribute("LowFX",false)
 end
 for _,q in ipairs(parts(root[id])) do row(id,q) end
 p:SetAttribute("MapZone","starter");advance(.15)
 assert(not workspace:FindFirstChild("Giant duck") and not workspace:FindFirstChild("Aurora sky"),"zone exit")
end
if G then
 p:SetAttribute("MapZone","aurora");advance(.2)
 assert(workspace:FindFirstChild("Giant duck") and workspace:FindFirstChild("Aurora sky"))
 giant.Destroying:Fire();aurora.Destroying:Fire();advance(.2)
 assert(not workspace:FindFirstChild("Giant duck") and not workspace:FindFirstChild("Aurora sky"))
 p:SetAttribute("MapZone","stormglass");advance(.3)
 assert(not workspace:FindFirstChild("Giant duck") and not workspace:FindFirstChild("Aurora sky"),"destroy cleanup")
 print("Later world visuals PASS, minimum actual AABB island clearance "..minClear)
else print("Baseline actual geometry export PASS") end