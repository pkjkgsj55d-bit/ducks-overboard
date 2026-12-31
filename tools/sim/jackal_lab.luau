-- Studio-only fixture playback smoke against real PetMeshes and source model.
VERBOSE=false
local me=addPlayer("Viewer",1170,700,2)
raw[me].p.UserId=1
local folder={}
function folder:WaitForChild(n) assert(SRC[n],n); return {__mod=n,Parent=self} end
local parent={}
function parent:WaitForChild(n)
    if n=="PetData" then return folder end
    assert(SRC[n],n);return {__mod=n,Parent=self}
end
local ctx={player=me,cache={}}
local function execute(n)
    local f=assert(loadstring(SRC[n],n))
    local env=envFor(ctx,n,{Parent=parent})
    env.os={clock=function() return clock end}
    setfenv(f,env); context=ctx; local m=f(); context=nil;return m
end
local function advance(t)
    for _=1,math.ceil(t*60) do step(1/60) end
end
-- Live game gate: outside Studio, no load/model/UI and no event listener.
local studio=methods.IsStudio
methods.IsStudio=function()return false end
local before=created
execute("JackalMotionLab")
assert(created==before and not me.PlayerGui:FindFirstChild("JackalMotionLab"))
methods.IsStudio=studio
local Meshes=execute("PetMeshes")
ctx.cache.PetMeshes=Meshes
local original=Meshes.pose
local lastFraction,poses=0,0
function Meshes.pose(pet,cf,t,moving,action,gait)
    assert(action and action[1]=="Skill" and action[2]>=0 and action[2]<=1)
    lastFraction=action[2];poses+=1
    return original(pet,cf,t,moving,action,gait)
end
local char=me.Character
execute("JackalMotionLab")
local gui=assert(me.PlayerGui:FindFirstChild("JackalMotionLab"))
local panel=gui.Panel
assert(not panel.Visible and gui.OpenLab.Visible)
local scene=panel.Scene
local world=scene.JackalTestWorld
local function assertModel()
    local m=assert(world:FindFirstChild("ActualJackalSkill"))
    local n=0
    for _,p in ipairs(m:GetDescendants()) do
        if p:IsA("MeshPart") then n+=1;assert(raw[p].geo and not p.CanCollide and not p.CanQuery and not p.CanTouch) end
    end
    assert(n==43 and scene.CurrentCamera==scene.LabCamera)
    return m
end
gui.OpenLab.Activated:Fire();advance(1.1)
assert(panel.Visible and not gui.OpenLab.Visible)
assertModel()
assert(math.abs(lastFraction-.44)<1e-8)
assert(panel.Status.Text:find("AIM HOLD") and panel.Status.Text:find(tostring(Meshes.get("jackal").clips.Skill[2])))
local steady=poses;before=created;advance(.4)
assert(poses==steady and created==before,"held view repeatedly repaints or allocates")
panel.Release.Activated:Fire();advance(.4)
assert(lastFraction>.54 and lastFraction<1)
advance(1.2)
assert(lastFraction==1 and panel.Status.Text:find("COMPLETE"))
steady=poses;advance(.3);assert(poses==steady)
panel.Hold.Activated:Fire();advance(.05);assert(lastFraction==.44)
panel.Replay.Activated:Fire();advance(.3);assert(lastFraction<.44)
panel.Close.Activated:Fire();advance(.2)
assert(not panel.Visible and gui.OpenLab.Visible and not world:FindFirstChild("ActualJackalSkill"))
steady=poses;advance(.4);assert(poses==steady)
-- F7 toggles; reopen creates exactly one visible model, then character-added closes.
local input=game:GetService("UserInputService")
input.InputBegan:Fire({KeyCode=Enum.KeyCode.F7},false);advance(.2);assertModel()
me.CharacterAdded:Fire(char);advance(.2)
assert(not panel.Visible and #world:GetChildren()==1 and live==0)
assert(me.Character==char,"fixture changed player state")
print("JackalMotionLab actual Studio fixture passed: live gate, real model, .44 hold, release/replay, no stale frame allocation, button/key/character cleanup, samples",Meshes.get("jackal").clips.Skill[2])
