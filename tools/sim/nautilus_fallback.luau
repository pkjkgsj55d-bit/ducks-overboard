-- Fresh runtime, simulated denied/unavailable EditableMesh API. Premium native B is visible.
VERBOSE=false
FAIL=true
local me=addPlayer("NautilusFallback",1366,768,2)
local parent,petData={},{}
function petData:WaitForChild(n) assert(SRC[n]);return {__mod=n,Parent=petData} end
function parent:WaitForChild(n) if n=="PetData" then return petData end;assert(SRC[n]);return {__mod=n,Parent=parent} end
local ctx={player=me,cache={HatchCinema={prepare=function() end}}}
local f=assert(loadstring(SRC.PetVisuals,"PetVisuals"));setfenv(f,envFor(ctx,"PetVisuals",{Parent=parent}))
context=ctx;local visual=f();context=nil
local gui=Instance.new("ScreenGui");gui.Parent=me.PlayerGui
local v=Instance.new("ViewportFrame");v.Size=UDim2.fromOffset(100,100);v.Parent=gui;setSize(v,100,100)
local stop=visual.mountPreview(v,"nautilus",false,1)
for _=1,660 do step(1/30) end
assert(not ctx.cache.PetMeshes.get("nautilus"))
local count=0;for _,p in ipairs(v.PetPreviewWorld:GetDescendants()) do if p:IsA("BasePart") then assert(not p:IsA("MeshPart"));count+=1 end end
assert(count==41,"premium native Nautilus survives without mesh API")
assert(v.PetPreviewWorld.nautilus:FindFirstChild("NautilusSpiral"))
stop();assert(not v:FindFirstChild("PetPreviewWorld") and v.CurrentCamera==nil)
print("PASS actual denied mesh API keeps premium 41-part Nautilus portrait and cleanup")
