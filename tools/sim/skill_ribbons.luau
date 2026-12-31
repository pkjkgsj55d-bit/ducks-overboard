-- Strict presentation regression. Simulator coordinates are inputs to an offline motion study.
VERBOSE=false
local me=addPlayer("Artist",1366,768,2)
local cam=Instance.new("Camera")
cam.CFrame=CFrame.new(0,11,0)
raw[workspace].p.CurrentCamera=cam
local parent={}
function parent:WaitForChild(n)
    assert(SRC[n],n)
    return {__mod=n,Parent=self}
end
local ctx={player=me,cache={PetMeshes={},HatchCinema={prepare=function() end}}}
local chunk=assert(loadstring(SRC.PetVisuals,"PetVisuals"))
setfenv(chunk,envFor(ctx,"PetVisuals",{Parent=parent}))
context=ctx
local visuals=chunk()
context=nil
local effects=workspace.PetPresentation.Effects
local V=Vector3.new
local aim=V(0,9,0)
local route={V(-3,9,-3),V(4,9,3),V(4,9,-4),V(-3,9,3),V(0,9,0)}
local charged={leviathan=true,moth=true,hydra=true,jackal=true}
local function stars()
    local list={}
    for _,part in effects:GetDescendants() do
        if part.Name=="CastStar" then
            assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery)
            table.insert(list,part)
        end
    end
    return list
end
local species={"sproutling","lantern","comet","gull","tidecrab","ray","nautilus","oracle","leviathan","moth","jackal","hydra"}
for _,id in species do
    local origin=if charged[id] then V(0,9,4) else V(0,9,10)
    if charged[id] then
        visuals.skill(id,"SkillStart",origin,aim,route,me)
        step(.08)
        visuals.skill(id,"SkillMark",origin,aim,route,me)
    end
    visuals.skill(id,"SkillRelease",origin,aim,route,me)
    local heads=stars()
    assert(#heads>=3 and #heads<=6,id)
    local allocated=created
    for frame=1,if id=="hydra" then 130 else 65 do
        step(1/60)
        if id=="hydra" and (frame==25 or frame==50 or frame==76) then
            visuals.skill(id,"SkillMark",origin,aim,{},me)
            assert(#stars()==3,"Hydra cut short")
        end
        for i,head in heads do
            if head.Transparency<1 then
                local p=head.Position
                assert(p.Magnitude<35 and p.Y>=6,id)
                if SHOTS then
                    print("path",id,frame,i,p.X,p.Y-6.25,p.Z,head.Color.R,head.Color.G,head.Color.B)
                end
            end
        end
    end
    assert(created==allocated,"allocated while moving "..id)
    for _=1,25 do step(1/60) end
    assert(#effects:GetChildren()==0,id.." cleanup")
    me:SetAttribute("LowFX",true)
    visuals.skill(id,"SkillRelease",origin,aim,{},me)
    assert(#stars()==0)
    visuals.cancelSkill(me)
    me:SetAttribute("LowFX",false)
    visuals.skill(id,"SkillRelease",origin,aim,{},me)
    step(.05)
    me:SetAttribute("LowFX",true)
    step(.05)
    for _,head in stars() do assert(head.Transparency==1) end
    visuals.cancelSkill(me)
    step(.05)
    assert(#effects:GetChildren()==0)
    me:SetAttribute("LowFX",false)
end
print("PASS: 12 releases, 4 starts/marks, Hydra echoes, stable allocations, LowFX, cancel, timed cleanup")
