-- Actual PetMeshes decoder + actual PetVisuals action path, using the strict simulator engine.
-- A and B use identical driver. Robox native rendering and GPU/FPS are NOT tested.
VERBOSE=false
local me,meRoot,meHuman=addPlayer("Me",1366,768,2)
raw[me].p.UserId=1
local cam=Instance.new("Camera"); cam.CFrame=CFrame.new(0,11,0); raw[workspace].p.CurrentCamera=cam
local petData={}
function petData:WaitForChild(n) assert(SRC[n],"missing PetData module "..n); return {__mod=n,Parent=self} end
local parent={}
function parent:WaitForChild(n)
    if n=="PetData" then return petData end
    assert(SRC[n],"missing module "..n)
    return {__mod=n,Parent=self}
end
local ctx={player=me,cache={HatchCinema={prepare=function() end}}}
local function loadActual(name)
    local f=assert(loadstring(SRC[name],name))
    local env=envFor(ctx,name,{Parent=parent})
    -- Deterministic simulator time for module visual phase sampling; no source rewrite.
    env.os={clock=function() return clock end}
    setfenv(f,env)
    context=ctx; local m=f(); context=nil; return m
end
local Meshes=loadActual("PetMeshes")
ctx.cache.PetMeshes=Meshes
local function advance(t)
    for _=1,math.ceil(t*60) do step(1/60) end
end
context=ctx; Meshes.request("jackal"); context=nil
advance(.2)
local kit=assert(Meshes.get("jackal"),"real Meshes decoder failed")
local n=kit.clips.Skill[2]
assert(n==49 or n==121,"unexpected Skill samples")
assert(kit.clips.Skill[1]==2 and kit.clips.Skill[3]==216399)
assert(kit.clips.Idle[2]==41 and kit.clips.Move[2]==13 and kit.clips.Hatch[2]==55)
assert(buffer.len(kit.data)==216399+n*24*16 and kit.bones==24)
assert(#kit.pieces==43 and live==0 and meshes==43,"compacted/sculpted kit count mismatch")
local manual=assert(Meshes.create("jackal"))
manual.model.Parent=workspace
local pawPieces={}
for _,p in ipairs(manual.pieces) do
    local b=p.bone
    if b==11 or b==14 or b==17 or b==20 then
        table.insert(pawPieces,p)
        assert(raw[p.part].geo and #raw[p.part].geo.v>0,"missing real decoded vertices")
    end
end
assert(#pawPieces==8,"missing paw material pieces")
local function yMin(p)
    local lowest=math.huge
    for _,v in ipairs(raw[p.part].geo.v) do
        local y=p.part.CFrame.Position.Y+p.part.CFrame:VectorToWorldSpace(v*p.scale).Y
        assert(y==y and math.abs(y)<30,"bad quantized pose")
        lowest=math.min(lowest,y)
    end
    return lowest
end
local failures,minY=0,math.huge
local normals={}
for i=0,120 do
    Meshes.pose(manual,CFrame.identity,i/60,false,{"Skill",i/120})
    local perBone={}
    for _,p in ipairs(pawPieces) do
        local y=yMin(p)
        perBone[p.bone]=math.min(perBone[p.bone] or math.huge,y)
    end
    for _,y in pairs(perBone) do
        if y<-.005 then failures+=1 end
        minY=math.min(minY,y)
    end
end
Meshes.pose(manual,CFrame.identity,2.1,false,{"Skill",.44})
local holdMin,holdMax=math.huge,-math.huge
for _,p in ipairs(pawPieces) do
    local y=yMin(p);holdMin=math.min(holdMin,y);holdMax=math.max(holdMax,y)
end
if n==121 then
    assert(failures==0 and minY>0 and holdMin>0 and holdMax<.05,"B2 actual sampler contact regression")
else
    assert(failures>100 and minY<-.2 and holdMin>.1,"baseline A no longer matches established fixture")
end
print(string.format("Jackal actual decoder/sample n=%d, failure count=%d, minY=%.6f, hold min/max=%.6f/%.6f",n,failures,minY,holdMin,holdMax))
-- Unchanged clips execute at edges and fractional phases; each actual model pose must BulkMoveTo.
local prevBulk=bulk
for _,name in {"Idle","Move","Hatch"} do
    for _,u in {0,.1,.5,.99,1} do
        Meshes.pose(manual,CFrame.identity,clock,false,{name,u})
    end
end
assert(bulk-prevBulk==15)
manual.model:Destroy()
-- Actual PetVisuals path, real sculpted Meshes. Wrapper records action argument while
-- invoking the unchanged production pose on every call; cinematic unrelated fixture only.
local actionByModel={}
local renderPose=Meshes.pose
function Meshes.pose(pet,cf,t,moving,action,gait)
    actionByModel[pet.model]=action
    return renderPose(pet,cf,t,moving,action,gait)
end
local snapshots={}
function methods.JSONDecode(_,payload) assert(snapshots[payload]); return snapshots[payload] end
local slots={}
for i=1,4 do
    slots[i]={key="jackal:Normal:Normal",species="jackal",variant="Normal",tier="Normal"}
end
local payload=methods.JSONEncode(nil,slots); snapshots[payload]=slots
local visuals=loadActual("PetVisuals")
visuals.follow(me,"jackal",false)
me:SetAttribute("EquippedPetSlots",payload)
advance(.3)
local visible=workspace.PetPresentation.Followers
local effects=workspace.PetPresentation.Effects
assert(#visible:GetChildren()==4,"four slot render regression")
local primary=assert(visible:FindFirstChild("Slot1_jackal_Normal_Normal"))
local count=0
for _,p in ipairs(primary:GetDescendants()) do if p:IsA("MeshPart") then count+=1 end end
assert(count==43,"primary did not use actual sculpted kit")
local origin=Vector3.new(0,9,0); local aim=Vector3.new(0,9,5)
visuals.skill("jackal","SkillStart",origin,aim,{},me)
advance(1.1)
local a=actionByModel[primary];assert(a and a[1]=="Skill" and math.abs(a[2]-.44)<.000001,"actual hold marker not .44")
for i=2,4 do
    local model=assert(visible:FindFirstChild("Slot"..i.."_jackal_Normal_Normal"))
    assert(actionByModel[model]==nil,"secondary executed primary skill")
end
local stable=created
advance(.3)
assert(actionByModel[primary][2]==.44 and created==stable,"hold drift or per-frame allocation")
visuals.skill("jackal","SkillMark",origin,aim,{aim},me);advance(.12)
assert(actionByModel[primary][2]==.44,"mark prematurely advanced skill")
visuals.skill("jackal","SkillRelease",origin,aim,{aim},me)
advance(.35)
assert(actionByModel[primary] and actionByModel[primary][2]>.54,"release did not advance through impact")
advance(1.4)
assert(actionByModel[primary]==nil,"released skill never returned to idle")
-- Repeated cancel path: no stale animation, effect folders removed; respawn and cleanup.
visuals.skill("jackal","SkillStart",origin,aim,{},me)
advance(.2); visuals.cancelSkill(me);advance(.2)
assert(actionByModel[primary]==nil and #effects:GetChildren()==0,"cancel leaked effect or action")
me:SetAttribute("LowFX",true)
visuals.skill("jackal","SkillStart",origin,aim,{},me)
advance(1.0)
assert(actionByModel[primary] and actionByModel[primary][2]==.44)
visuals.cancelSkill(me);advance(.2)
assert(#effects:GetChildren()==0)
meHuman.Health=0;advance(.3);assert(#visible:GetChildren()==0)
meHuman.Health=100;advance(.3);assert(#visible:GetChildren()==4)
visuals.cleanup(me);advance(.3)
assert(#visible:GetChildren()==0 and #effects:GetChildren()==0 and live==0)
print("Jackal actual PetMeshes + PetVisuals strict scene passed: compact geometry, actual hold/mark/release/cancel, secondary isolation, LowFX, death/respawn/cleanup; no native render claim")
