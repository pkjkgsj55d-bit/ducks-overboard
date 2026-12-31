-- Identical A/B fixture and real four-follower client path, no mock mesh shortcuts.
VERBOSE=false
local me,meRoot,meHuman=addPlayer("Me",1366,768,2)
raw[me].p.UserId=1
local activeCamera=Instance.new("Camera"); activeCamera.CFrame=CFrame.new(0,11,0); raw[workspace].p.CurrentCamera=activeCamera
local dataFolder={}
function dataFolder:WaitForChild(n) assert(SRC[n],"missing actual data "..n);return {__mod=n,Parent=self} end
local parent={}
function parent:WaitForChild(n)
    if n=="PetData" then return dataFolder end
    assert(SRC[n],"missing module "..n);return {__mod=n,Parent=self}
end
local ctx={player=me,cache={HatchCinema={prepare=function() end}}}
local function actual(n)
    local f=assert(loadstring(SRC[n],n))
    local env=envFor(ctx,n,{Parent=parent})
    env.os={clock=function() return clock end}
    setfenv(f,env)
    context=ctx;local result=f();context=nil;return result
end
local function advance(t)
    for _=1,math.ceil(t*60) do step(1/60) end
end
local studio=methods.IsStudio
methods.IsStudio=function()return false end
local started=created
actual("CommonPetLab")
assert(not me.PlayerGui:FindFirstChild("CommonPetLab") and created==started,"live gate leaked fixture")
methods.IsStudio=studio
local Meshes=actual("PetMeshes");ctx.cache.PetMeshes=Meshes
local actionFor={}
local oldPose=Meshes.pose
function Meshes.pose(mesh,cf,t,moving,action,gait)
    actionFor[mesh.model]=action
    return oldPose(mesh,cf,t,moving,action,gait)
end
local Visuals=actual("PetVisuals");ctx.cache.PetVisuals=Visuals
local sculpted=SRC.Sproutling~=nil
local types={{"sproutling",34},{"lantern",38},{"comet",30},{"gull",26}}
local function meshes(model)
    local n=0
    for _,p in ipairs(model:GetDescendants()) do
        if p:IsA("MeshPart") then
            n+=1
            assert(raw[p].geo and p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch,"invalid real mesh part")
        end
    end
    return n
end
local character=me.Character
local oldSlots=me:GetAttribute("EquippedPetSlots")
actual("CommonPetLab")
local gui=assert(me.PlayerGui:FindFirstChild("CommonPetLab"))
assert(not gui.Panel.Visible and gui.OpenLab.Visible)
gui.OpenLab.Activated:Fire();advance(2)
assert(gui.Panel.Visible and workspace.CurrentCamera==activeCamera)
local fixed=CFrame.lookAt(Vector3.new(5.25,4.35,-6.6),Vector3.new(0,1.1,0))
local function checkCards()
    for _,entry in ipairs(types) do
        local card=gui.Panel["Card_"..entry[1]]
        local view=card.View
        local expected=if sculpted then entry[2] else 0
        assert(view.CurrentCamera and view.CurrentCamera.FieldOfView==35)
        assert((view.CurrentCamera.CFrame.Position-fixed.Position).Magnitude<1e-8)
        assert(view:FindFirstChild("PetPreviewWorld"),"actual preview missing")
        assert(meshes(view)==expected,entry[1].." wrong mesh count "..meshes(view).." needed "..expected)
        if sculpted then
            assert(Meshes.get(entry[1]) and #Meshes.get(entry[1]).pieces==expected)
            assert(card.Label.Text:find("SCULPTED")~=nil)
        else
            assert(Meshes.get(entry[1])==nil and card.Label.Text:find("FALLBACK")~=nil)
        end
    end
end
checkCards()
local steady=created;advance(.6);assert(created==steady,"stable preview allocated new instances")
gui.Panel.ToggleMotion.Activated:Fire();advance(.5);checkCards()
assert(gui.Panel.ToggleMotion.Text=="PLAY IDLE")
gui.Panel.ToggleMotion.Activated:Fire();advance(.5);checkCards()
gui.Panel.Close.Activated:Fire();advance(.3)
for _,entry in ipairs(types) do
    local view=gui.Panel["Card_"..entry[1]].View
    assert(not view.CurrentCamera and not view:FindFirstChild("PetPreviewWorld"),"close leaked viewport objects")
end
assert(not gui.Panel.Visible and gui.OpenLab.Visible and me.Character==character and me:GetAttribute("EquippedPetSlots")==oldSlots)
local input=game:GetService("UserInputService")
input.InputBegan:Fire({KeyCode=Enum.KeyCode.F7},false);advance(.5);checkCards()
me.CharacterAdded:Fire(character);advance(.3);assert(not gui.Panel.Visible)
-- Current four-slot follower path with four authentic species data in B; original A fallback.
local snapshots={}
function methods.JSONDecode(_,payload)assert(snapshots[payload]);return snapshots[payload] end
local slots={}
for i,entry in ipairs(types) do
    local tier=({"Gold","Diamond","Prismatic","Normal"})[i]
    slots[i]={key=entry[1]..":Normal:"..tier,species=entry[1],variant="Normal",tier=tier}
end
local payload=methods.JSONEncode(nil,slots);snapshots[payload]=slots
Visuals.follow(me,"sproutling",false)
me:SetAttribute("EquippedPetSlots",payload)
advance(.6)
local visible=workspace.PetPresentation.Followers
assert(#visible:GetChildren()==4)
local names={"Slot1_sproutling_Gold_Normal","Slot2_lantern_Diamond_Normal","Slot3_comet_Prismatic_Normal","Slot4_gull_Normal_Normal"}
local models={}
for i,entry in ipairs(types) do
    local m=assert(visible:FindFirstChild(names[i]))
    assert(meshes(m)==(if sculpted then entry[2] else 0))
    models[i]=m
end
steady=created;advance(.6);assert(created==steady,"follower idle allocated instances")
meRoot.CFrame=CFrame.new(12,9,0);advance(.7)
assert(#visible:GetChildren()==4)
local anchor1=models[1].EditionBadgeAnchor.Position
local anchor2=models[2].EditionBadgeAnchor.Position
assert(anchor1.X>11 and (anchor1-anchor2).Magnitude>4,"formation lost separation")
me:SetAttribute("LowFX",true);advance(.4)
assert(#visible:GetChildren()==4)
for i,e in ipairs(types) do assert(meshes(models[i])==(if sculpted then e[2] else 0)) end
Visuals.skill("sproutling","SkillRelease",Vector3.new(12,9,0),Vector3.new(12,9,5),{},me)
advance(.3)
if sculpted then
    assert(actionFor[models[1]] and actionFor[models[1]][1]=="Skill","primary common skill not animated")
    for i=2,4 do assert(actionFor[models[i]]==nil,"secondary common pet played primary skill") end
end
Visuals.cancelSkill(me);advance(.2)
if sculpted then assert(actionFor[models[1]]==nil,"primary action leaked") end
meHuman.Health=0;advance(.3);assert(#visible:GetChildren()==0)
meHuman.Health=100;advance(.3);assert(#visible:GetChildren()==4)
Visuals.cleanup(me);advance(.3);assert(#visible:GetChildren()==0 and (if sculpted then live==0 else (live or 0)==0))
assert(workspace.CurrentCamera==activeCamera)
print("CommonPetLab real A/B fixture + four-slot followers passed",if sculpted then "B SCULPTED 34/38/30/26" else "A PROCEDURAL",": fixed camera, still/idle, actual mesh status, no frame instance allocation, F7/close/respawn, LowFX, primary skill & cleanup")
