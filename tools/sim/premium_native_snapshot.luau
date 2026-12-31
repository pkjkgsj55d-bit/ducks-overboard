-- Exact source Part snapshot, forced denied mesh API, static portrait phase .4.
-- Offline shape proxy only; no native rendering claim.
VERBOSE=false
FAIL=true
local me=addPlayer("NativeSnapshot",1366,768,2)
local parent,petData={},{}
function petData:WaitForChild(n) assert(SRC[n]);return {__mod=n,Parent=petData} end
function parent:WaitForChild(n) if n=="PetData" then return petData end;assert(SRC[n]);return {__mod=n,Parent=parent} end
local ctx={player=me,cache={HatchCinema={prepare=function()end}}}
local f=assert(loadstring(SRC.PetVisuals,"PetVisuals"));setfenv(f,envFor(ctx,"PetVisuals",{Parent=parent}))
context=ctx;local visual=f();context=nil
local gui=Instance.new("ScreenGui");gui.Parent=me.PlayerGui
for _,id in ipairs({"oracle","nautilus"}) do
 local v=Instance.new("ViewportFrame");v.Size=UDim2.fromOffset(100,100);v.Parent=gui;setSize(v,100,100)
 local stop=visual.mountPreview(v,id,false,1)
 local out={};local spheres=0
 for _,part in ipairs(v.PetPreviewWorld:GetDescendants()) do
  if part:IsA("BasePart") then
   assert(not part:IsA("MeshPart"))
   local c,s,col=part.CFrame,part.Size,part.Color
   local mesh=part:FindFirstChildOfClass("SpecialMesh")
   local builtin=mesh and mesh.MeshType==Enum.MeshType.Sphere
   if builtin then
    spheres+=1
    assert(mesh.Scale==Vector3.new(1,1,1) and mesh.Offset==Vector3.zero and part.Shape==Enum.PartType.Block)
   end
   local shape=if builtin then "Ball" elseif part.ClassName=="WedgePart" then "Wedge" elseif part:IsA("Part") and part.Shape then part.Shape.Name else "Block"
   table.insert(out,string.format('{"p":[%.5f,%.5f,%.5f],"r":[%s],"s":[%.5f,%.5f,%.5f],"c":[%.5f,%.5f,%.5f],"a":%.3f,"m":"%s","h":"%s"}',c.X,c.Y,c.Z,table.concat(c.r,","),s.X,s.Y,s.Z,col.R,col.G,col.B,part.Transparency,part.Material.Name,shape))
  end
 end
 print("SNAP\t"..id.."\t["..table.concat(out,",").."]")
 print("BUILTIN_SPHERES",id,spheres)
 stop();v:Destroy()
end
