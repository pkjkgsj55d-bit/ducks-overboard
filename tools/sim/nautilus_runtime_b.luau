-- Real packed loader, actual PetVisuals render loop, strict mock engine only.
VERBOSE=false
local me,hrp,human=addPlayer("NautilusB",1366,768,2)
raw[me].p.UserId=1
local cam=Instance.new("Camera"); cam.CFrame=CFrame.new(0,11,0); raw[workspace].p.CurrentCamera=cam
local parent,petData={},{}
function petData:WaitForChild(n) assert(SRC[n],n); return {__mod=n,Parent=petData} end
function parent:WaitForChild(n) if n=="PetData" then return petData end; assert(SRC[n],n); return {__mod=n,Parent=parent} end
local ctx={player=me,cache={}}
local peer=addPlayer("Peer",1366,768,2)
me:SetAttribute("PetMuted",true)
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
 local cancel,duration=visual.hatch("nautilus",Vector3.new(0,9,0),false,low,if low then me else peer)
 assert(math.abs(duration-(if low then .9 else 1.54))<1e-6)
 advance(duration*.8)
 local group=assert(effects:FindFirstChild("Hatch_nautilus"))
 assert(meshCount(group)==23,"hatch fallback")
 local model=assert(group:FindFirstChild("nautilus"))
 assert(calls[model].action[1]=="Hatch" and calls[model].action[2]>=.6)
 assert(cam.CFrame==before)
 cancel(); assert(not effects:FindFirstChild("Hatch_nautilus"))
end
-- Normal owner now receives the full Eclipse, still with the same packed pet.
me:SetAttribute("LowFX",false)
local before=cam.CFrame
local cancel,duration=visual.hatch("nautilus",Vector3.new(0,9,0),false,true,me)
assert(duration==696/30,"normal owner uses full Eclipse")
local cinema=assert(me.PlayerGui:FindFirstChild("HatchCinema"))
setSize(cinema,1366,768)
step(600/30)
assert(not cinema.AwardedPet.Visible,"premature packed hero reveal")
step(4/30);advance(.15)
assert(cinema.AwardedPet.Visible and cinema.AwardedPet:GetAttribute("PetId")=="nautilus","exact owner hero")
assert(meshCount(cinema.AwardedPet)==23,"packed viewport hero")
local hero=assert(cinema.AwardedPet.PetPreviewWorld:FindFirstChild("nautilus"))
local previous=assert(calls[hero]).t
advance(.2);assert(calls[hero].t>previous,"packed hero animation did not advance")
assert(cam.CFrame==before,"cinema moved gameplay camera")
cancel();assert(not me.PlayerGui:FindFirstChild("HatchCinema") and not effects:FindFirstChild("Hatch_nautilus"),"owner scene cleanup")
-- Continue the original follower checks in LowFX, then switch back to Normal.
me:SetAttribute("LowFX",true)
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
local function prewarmed()
 local n=0
 for _,d in pairs(raw) do if d.cls=="EditableImage" and d.dead then n+=1 end end
 return n
end
for _=1,1200 do if prewarmed()==4 then break end;step(1/60) end
assert(prewarmed()==4,"all four background textures must compact before stable-allocation measurement")
local count=created;advance(1);assert(created==count,"stable render allocates after bounded prewarm")
human.Health=0;advance(.3);assert(#followers:GetChildren()==0)
visual.cleanup(me)
print("PASS actual Nautilus packed 23 pieces and 4 clips; owner Eclipse, peer and LowFX world hatches; four followers 92 parts, idle/move/primary skill/release, LowFX, no stable allocation, cleanup")
