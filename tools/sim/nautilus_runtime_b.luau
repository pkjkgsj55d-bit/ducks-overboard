-- Real packed loader, actual PetVisuals render loop, strict mock engine only.
VERBOSE=false
local me,hrp,human=addPlayer("NautilusB",1366,768,2)
raw[me].p.UserId=1
local cam=Instance.new("Camera"); cam.CFrame=CFrame.new(0,11,0); raw[workspace].p.CurrentCamera=cam
local parent,petData={},{}
function petData:WaitForChild(n) assert(SRC[n],n); return {__mod=n,Parent=petData} end
function parent:WaitForChild(n) if n=="PetData" then return petData end; assert(SRC[n],n); return {__mod=n,Parent=parent} end
local ctx={player=me,cache={HatchCinema={prepare=function()end,play=function()return {update=function()end,stop=function()end}end}}}
local f=assert(loadstring(SRC.PetVisuals,"PetVisuals"))
local env=envFor(ctx,"PetVisuals",{Parent=parent});env.os={clock=function()return clock end};setfenv(f,env)
context=ctx;local visual=f();context=nil
local M=ctx.cache.PetMeshes
local pose=M.pose
local calls={}
M.pose=function(p,cf,t,moving,action,gait)
 pose(p,cf,t,moving,action,gait)
 calls[p.model]={moving=moving,action=action,t=t}
end
local function advance(t) for _=1,math.ceil(t*60) do step(1/60) end end
local function meshCount(m)
 local n=0; for _,p in ipairs(m:GetDescendants()) do if p:IsA("MeshPart") then
  n+=1; assert(p.Anchored and not p.CanCollide and not p.CanTouch and not p.CanQuery)
 end end
 return n
end
-- Cold request then actual 23 piece content creation. No substitute asset path.
M.request("nautilus"); for _=1,200 do if M.get("nautilus") then break end; advance(.1) end
local kit=assert(M.get("nautilus"),"packed Nautilus failed")
assert(#kit.pieces==23 and kit.bones==9 and buffer.len(kit.data)==132665)
assert(kit.clips.Idle[1]==3.4 and kit.clips.Move[1]==1.5 and kit.clips.Hatch[1]==1.7 and kit.clips.Skill[1]==1.8)
local effects=workspace.PetPresentation.Effects
for _,low in ipairs({false,true}) do
 me:SetAttribute("LowFX",low)
 local before=cam.CFrame
 local cancel,duration=visual.hatch("nautilus",Vector3.new(0,9,0),false,true,me)
 assert(math.abs(duration-(if low then .9 else 1.54))<1e-6)
 advance(duration*.8)
 local group=assert(effects:FindFirstChild("Hatch_nautilus"))
 assert(meshCount(group)==23,"hatch fallback")
 local model=assert(group:FindFirstChild("nautilus"))
 assert(calls[model].action[1]=="Hatch" and calls[model].action[2]>=.6)
 assert(cam.CFrame==before)
 cancel(); assert(not effects:FindFirstChild("Hatch_nautilus"))
end
local slots={}
for i=1,4 do slots[i]={key="nautilus:Normal:Normal",species="nautilus",variant="Normal",tier="Normal"} end
local payload=methods.JSONEncode(nil,slots)
function methods.JSONDecode(_,s) assert(s==payload);return slots end
me:SetAttribute("EquippedPetSlots",payload)
visual.follow(me,"nautilus",false)
advance(.3)
local followers=workspace.PetPresentation.Followers
assert(#followers:GetChildren()==4)
local models={}
for i=1,4 do
 local m=assert(followers:FindFirstChild("Slot"..i.."_nautilus_Normal_Normal"))
 assert(meshCount(m)==23);models[i]=m
end
local a=models[1].Shell.CFrame
advance(.35)
assert(models[1].Shell.CFrame~=a,"idle didn't move")
hrp.CFrame=CFrame.new(12,9,0);advance(.3)
assert(calls[models[1]].moving==true)
visual.skill("nautilus","SkillStart",Vector3.new(12,9,0),Vector3.new(12,9,5),{},me)
advance(.5)
assert(calls[models[1]].action[1]=="Skill")
for i=2,4 do assert(calls[models[i]].action==nil) end
visual.skill("nautilus","SkillRelease",Vector3.new(12,9,0),Vector3.new(12,9,5),{},me)
advance(.65)
assert(calls[models[1]].action[1]=="Skill" and calls[models[1]].action[2]>.44)
visual.cancelSkill(me);advance(.2)
assert(calls[models[1]].action==nil)
me:SetAttribute("LowFX",false);advance(.3)
assert(#followers:GetChildren()==4 and meshCount(followers)==92)
local count=created;advance(1);assert(created==count)
human.Health=0;advance(.3);assert(#followers:GetChildren()==0)
visual.cleanup(me)
print("PASS actual Nautilus packed 23 pieces and 4 clips; both hatches; four followers 92 parts, idle/move/primary skill/release, LowFX, no stable allocation, cleanup")
