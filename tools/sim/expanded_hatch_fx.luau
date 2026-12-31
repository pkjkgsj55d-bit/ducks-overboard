-- Real PetVisuals native-geometry hatch path. Deterministic isolated visual clock
-- plus mock engine API; counts effect geometry/emission, not rendered pixels.
VERBOSE=false
local me=addPlayer("HatchFx",1366,768,2)
local cam=Instance.new("Camera"); cam.CFrame=CFrame.new(0,11,0); raw[workspace].p.CurrentCamera=cam
local parent={}
function parent:WaitForChild(n) assert(SRC[n]); return {__mod=n,Parent=self} end
local ctx={player=me,cache={PetMeshes={request=function()end,create=function() return nil end},HatchCinema={prepare=function()end,play=function()return function()end end}}}
local f=assert(loadstring(SRC.PetVisuals,"PetVisuals"))
local env=envFor(ctx,"PetVisuals",{Parent=parent}); env.os={clock=function() return clock end}; setfenv(f,env)
context=ctx; local visual=f(); context=nil
local effects=workspace.PetPresentation.Effects
local emit={}
local prior=methods.Emit
function methods.Emit(instance,n) prior(instance,n); table.insert(emit,n) end
local function advance(t) for _=1,math.ceil(t*30) do step(1/30) end end
local function beams(model)
 local n=0
 for _,c in ipairs(model:GetDescendants()) do if c:IsA("Beam") then n+=1 end end
 return n
end
for index,id in ipairs({"ray","nautilus","oracle"}) do
 local before=cam.CFrame
 local cancel,duration=visual.hatch(id,Vector3.new(0,9,0),false,false,me)
 assert(math.abs(duration-(1.22+.16*index))<1e-6)
 local group=assert(effects:FindFirstChild("Hatch_"..id))
 assert(beams(group)==4)
 advance(duration*.65)
 assert(beams(group)==12,id.." release two additional rings")
 assert(emit[#emit]==14+3*index)
 assert(cam.CFrame==before)
 cancel(); assert(not effects:FindFirstChild("Hatch_"..id))
 me:SetAttribute("LowFX",true)
 local low,seconds=visual.hatch(id,Vector3.new(0,9,0),false,false,me)
 assert(seconds==.9)
 group=assert(effects:FindFirstChild("Hatch_"..id));advance(.65)
 assert(beams(group)==4 and emit[#emit]==5)
 low(); assert(not effects:FindFirstChild("Hatch_"..id))
 me:SetAttribute("LowFX",false)
end
assert(#effects:GetChildren()==0)
print("Actual expanded hatch FX: 3 species colors, short bounded 12 beams, 17/20/23 sparks, LowFX4 beams/5 sparks, same camera and cancellation")
