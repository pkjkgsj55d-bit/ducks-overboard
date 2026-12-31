-- Actual PetVisuals + PetMeshes source with strict fake Roblox mesh APIs.
-- Native geometry and exported mesh extents are real source data; no pixel rendering.
VERBOSE=false
local me=addPlayer("Portrait",1366,768,2)
local parent,petData={},{}
function petData:WaitForChild(n) assert(SRC[n],"missing PetData "..n); return {__mod=n,Parent=petData} end
function parent:WaitForChild(n) if n=="PetData" then return petData end; assert(SRC[n],"missing "..n); return {__mod=n,Parent=parent} end
local ctx={player=me,cache={HatchCinema={prepare=function() end}}}
local chunk=assert(loadstring(SRC.PetVisuals,"PetVisuals"))
setfenv(chunk,envFor(ctx,"PetVisuals",{Parent=parent}))
context=ctx; local visuals=chunk(); context=nil
local Framing=ctx.cache.PetPreviewFraming
local gui=Instance.new("ScreenGui"); gui.Parent=me.PlayerGui
local function advance(t) for _=1,math.ceil(t*30) do step(1/30) end end
local V,C=Vector3.new,CFrame.new
local old={
 leviathan={V(4.8,3.6,-6),V(.6,1.35,0),34},
 jackal={V(5.6,3.6,-4.8),V(0,1.3,0),36},
 moth={V(5,4.5,-7.1),V(0,1.5,0),36},
 hydra={V(4.6,3.8,-6.4),V(0,1.5,0),34},
}
local oldDefault={V(3.5,2.9,-4.4),V(0,1.1,0),35}
local function worldCorners(view)
 local pts={}; local meshes=0
 for _,p in ipairs(view.PetPreviewWorld:GetDescendants()) do
  if p:IsA("BasePart") and p.Transparency<.98 then
   if p:IsA("MeshPart") then meshes+=1 end
   local h=p.Size*.5
   for _,x in ipairs({-1,1}) do for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
    table.insert(pts,(p.CFrame*C(h.X*x,h.Y*y,h.Z*z)).Position)
   end end end
  end
 end
 assert(#pts>0)
 return pts,meshes
end
local function projected(points,cam,fov,aspect)
 local b=-cam.LookVector
 local r=cam.RightVector
 local u=b:Cross(r)
 local pts={}
 for _,p in ipairs(points) do local delta=p-cam.Position; table.insert(pts,V(delta:Dot(r),delta:Dot(u),delta:Dot(b))) end
 return Framing.project(pts,{x=0,y=0,z=0,distance=0,aspect=aspect,fov=fov})
end
local function compare(view,id,w,h,animated)
 local points,meshes=worldCorners(view)
 local cam=view.CurrentCamera
 local previous=old[id] or oldDefault
 local a=projected(points,CFrame.lookAt(previous[1],previous[2]),previous[3],w/h)
 local b=assert(projected(points,cam.CFrame,cam.FieldOfView,w/h))
 local threshold=if animated then .985 else .945
 assert(math.max(math.abs(b.minX),math.abs(b.maxX),math.abs(b.minY),math.abs(b.maxY))<=threshold,id.." cropped")
 local newFill=math.max(b.width,b.height)
 assert(newFill>.59,id.." too small")
 assert(view.Ambient.R>147/255 and view.Ambient.G>163/255)
 assert(view.LightDirection:Dot(-cam.CFrame.LookVector)>.6,"key must light the visible model")
 print("FIT",id,w,h,meshes,if a then string.format("%.3f/%.3f",a.width,a.height) else "inside camera",string.format("%.3f/%.3f",b.width,b.height))
 return a,b,meshes
end
local sculpted={sproutling=true,lantern=true,comet=true,gull=true,leviathan=true,jackal=true,moth=true,hydra=true,oracle=true,nautilus=true}
local ids={"sproutling","lantern","comet","gull","leviathan","jackal","moth","hydra","tidecrab","ray","nautilus","oracle"}
for _,id in ipairs(ids) do
 local v=Instance.new("ViewportFrame"); v.Size=UDim2.fromOffset(100,100); v.Parent=gui; setSize(v,100,100)
 context=ctx; local cleanup=visuals.mountPreview(v,id,false,1); context=nil
 compare(v,id,100,100,false)
 if sculpted[id] then
  -- Real export loader executes through strict editable-mesh API fixtures.
  for _=1,400 do
   advance(.1)
   local _,meshes=worldCorners(v)
   if meshes>0 then break end
  end
  local _,_,meshes=compare(v,id,100,100,false)
  assert(meshes>0,id.." never upgraded to actual exported mesh geometry")
  if id=="oracle" then assert(meshes==22) elseif id=="nautilus" then assert(meshes==23) end
 end
 setSize(v,80,125); compare(v,id,80,125,false)
 setSize(v,88,43); compare(v,id,88,43,false)
 cleanup(); assert(v.CurrentCamera==nil and not v:FindFirstChild("PetPreviewWorld"))
 cleanup(); v:Destroy()
end
-- Real animated sculpted heroes for all chase species. Sample a full yaw cycle
-- and multiple idle clips at two aspect ratios; verify no camera churn.
os=table.clone(os); os.clock=function() return clock end
for _,id in ipairs({"leviathan","jackal","moth","hydra","sproutling","lantern","comet","gull","oracle","nautilus"}) do
 local v=Instance.new("ViewportFrame"); v.Size=UDim2.fromOffset(216,218); v.Parent=gui; setSize(v,216,218)
 context=ctx; local cleanup=visuals.mountPreview(v,id,true,216/218); context=nil
 local camera=v.CurrentCamera
 local initial=camera.CFrame.Position
 local count=created
 for i=1,90 do
  advance(.1)
  local points=worldCorners(v)
  local box=assert(projected(points,camera.CFrame,camera.FieldOfView,216/218))
  assert(math.max(math.abs(box.minX),math.abs(box.maxX),math.abs(box.minY),math.abs(box.maxY))<.995,id.." animated square cropped at "..i)
 end
 compare(v,id,216,218,true)
 assert((camera.CFrame.Position-initial).Magnitude<1e-6 and created==count,id.." animation churned camera or allocation")
 setSize(v,96,132)
 if old[id] then assert((camera.CFrame.Position-initial).Magnitude>.01,id.." original hero failed aspect refit") end
 -- A tall sculpt may already fit a narrower portrait without moving the camera.
 assert(v.CurrentCamera==camera and created==count,id.." aspect resize churned camera or allocation")
 for i=1,90 do
  advance(.1)
  local points=worldCorners(v)
  local box=assert(projected(points,camera.CFrame,camera.FieldOfView,96/132))
  assert(math.max(math.abs(box.minX),math.abs(box.maxX),math.abs(box.minY),math.abs(box.maxY))<.995,id.." animated narrow cropped at "..i)
 end
 compare(v,id,96,132,true)
 cleanup(); assert(not v.CurrentCamera and not v:FindFirstChild("PetPreviewWorld"))
 v:Destroy()
end
print("PASS actual procedural and exported geometry fit, viewer-side key, resize, upgrade, all ten sculpted full yaw cycles and cleanup; no native render claim")
