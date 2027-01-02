-- Real PetVisuals native-geometry hatch path. Deterministic isolated visual clock
-- plus mock engine API; counts effect geometry/emission, not rendered pixels.
VERBOSE=false
local me=addPlayer("HatchFx",1366,768,2)
local cam=Instance.new("Camera"); cam.CFrame=CFrame.new(0,11,0); raw[workspace].p.CurrentCamera=cam
local parent={}
function parent:WaitForChild(n) assert(SRC[n]); return {__mod=n,Parent=self} end
local ctx={player=me,cache={PetMeshes={request=function()end,create=function() return nil end},HatchCinema={Length=23.2,prepare=function()end,play=function()return {update=function()end,stop=function()end} end}}}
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
-- Real peer sees the actual source-egg shell, not private odds or prize-colored egg.
local egg=ctx.cache.PetCatalog.LimitedEgg
local stopPeer=visual.hatch("frostbell",Vector3.new(0,9,0),false,false,me,{eggId=egg.id})
local shell
for _,q in ipairs(effects.Hatch_frostbell:GetDescendants()) do if q:IsA("BasePart") and q:GetAttribute("EggId")==egg.id then shell=q end end
assert(shell and shell.Color.R==egg.shell.R and shell.Color.G==egg.shell.G and shell.Color.B==egg.shell.B,"peer source egg identity")
stopPeer()
-- Local-owner path is explicitly camera-stable and cancels both injected
-- cinema overlay lifetime and actual localized group when skipped.
local before=cam.CFrame
local cameraType=cam.CameraType
local closed=0
ctx.cache.HatchCinema.play=function() return {update=function()end,stop=function()closed+=1 end} end
local stop,seconds=visual.hatch("oracle",Vector3.new(0,9,0),false,true,me)
assert(math.abs(seconds-23.2)<1e-6)
advance(.95)
assert(cam.CFrame==before and cam.CameraType==cameraType)
visual.skip(); assert(closed==1 and #effects:GetChildren()==0)
stop(); assert(closed==1)
assert(cam.CFrame==before and cam.CameraType==cameraType)
assert(#effects:GetChildren()==0)
print("Actual expanded hatch FX: 3 species colors, short bounded 12 beams, 17/20/23 sparks, LowFX4 beams/5 sparks, same camera and cancellation")
