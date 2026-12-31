-- Strict fake-Roblox follower presentation. Uses the real PetVisuals module;
-- native Roblox JSONDecode and optional mesh/cinema assets are fixture substitutes only.
VERBOSE=false
local me,meRoot,meHuman=addPlayer("Me",1366,768,2)
raw[me].p.UserId=1
local cam=Instance.new("Camera"); cam.CFrame=CFrame.new(0,11,0); raw[workspace].p.CurrentCamera=cam
local snapshots={}
function methods.JSONDecode(_,payload)
    assert(snapshots[payload],"unrecognized JSON fixture")
    return snapshots[payload]
end
local function publish(plr,slots)
    local rawJson=methods.JSONEncode(nil,slots)
    snapshots[rawJson]=slots
    plr:SetAttribute("EquippedPetSlots",rawJson)
end
local function copy(species,variant,tier)
    return {key=species..":"..variant..":"..tier,species=species,variant=variant,tier=tier}
end
local gold=copy("sproutling","crimson","Gold")
local diamond=copy("lantern","Normal","Diamond")
local prism=copy("gull","eclipse","Prismatic")
local rare=copy("leviathan","meteor","Gold")
local fakeMeshActions={}
local fakeMeshes={request=function() end,
    get=function(id) return if id=="leviathan" then true else nil end,
    create=function(id)
        if id~="leviathan" then return nil end
        local m=Instance.new("Model"); m.Name=id
        local marker=Instance.new("Part")
        marker.Name="FixtureSculptedClone"; marker.Anchored=true; marker.CanCollide=false
        marker.CanTouch=false; marker.CanQuery=false; marker.Size=Vector3.new(1,1,1); marker.Parent=m
        return {model=m,marker=marker}
    end,
    pose=function(mesh,cf,_,_,action) mesh.marker.CFrame=cf; fakeMeshActions[mesh.model]=action end}
local parent={}
function parent:WaitForChild(n) assert(SRC[n],"missing test dependency "..n); return {__mod=n,Parent=self} end
local ctx={player=me,cache={PetMeshes=fakeMeshes,HatchCinema={prepare=function() end}}}
local chunk=assert(loadstring(SRC.PetVisuals,"PetVisuals"))
setfenv(chunk,envFor(ctx,"PetVisuals",{Parent=parent}))
context=ctx; local visuals=chunk(); context=nil
local visible=workspace.PetPresentation.Followers
local function advance(t)
    for _=1,math.ceil(t*30) do step(1/30) end
end
local function names()
    local out={}
    for _,m in ipairs(visible:GetChildren()) do out[m.Name]=m end
    return out
end
local function count() return #visible:GetChildren() end
local function equal(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function marked(model,kind)
    local n=0
    for _,p in ipairs(model:GetDescendants()) do if p.Name==kind then n+=1 end end
    return n
end
-- Real procedural native geometry, same species in two independently positioned slots.
visuals.follow(me,"sproutling",false)
publish(me,{gold,gold,diamond,prism}); advance(.3); equal(count(),4)
local models=names()
local m1=models.Slot1_sproutling_Gold_crimson; local m2=models.Slot2_sproutling_Gold_crimson
local m3=models.Slot3_lantern_Diamond_Normal; local m4=models.Slot4_gull_Prismatic_eclipse
assert(m1 and m2 and m3 and m4 and m1~=m2)
equal(marked(m1,"TierFacet"),1); equal(marked(m2,"EventGlint"),2)
equal(marked(m3,"TierFacet"),2); equal(marked(m3,"EventGlint"),0)
equal(marked(m4,"TierFacet"),3); equal(marked(m4,"EventGlint"),2)
local pos1=m1.EditionBadgeAnchor.Position; local pos2=m2.EditionBadgeAnchor.Position
assert((pos1-pos2).Magnitude>4,"duplicate followers share position")
for _,m in ipairs(visible:GetChildren()) do
 for _,part in ipairs(m:GetDescendants()) do
  if part:IsA("BasePart") then assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery) end
 end
end
-- Stable frame loop allocates no Instances; actual moving followers preserve separation.
local before=created; advance(1); equal(created,before)
meRoot.CFrame=CFrame.new(12,9,0); advance(.8)
assert(m1.EditionBadgeAnchor.Position.X>pos1.X+7)
assert((m1.EditionBadgeAnchor.Position-m2.EditionBadgeAnchor.Position).Magnitude>4)
me:SetAttribute("LowFX",true); advance(.3)
equal(count(),4); equal(marked(m4,"TierFacet"),3)
-- Adding/removing duplicate species from JSON alone triggers reconciliation.
publish(me,{gold}); advance(.3); equal(count(),1); equal(names().Slot1_sproutling_Gold_crimson,m1)
publish(me,{gold,gold,diamond,prism}); advance(.3); equal(count(),4)
meHuman.Health=0; advance(.3); equal(count(),0)
meHuman.Health=100; meRoot.CFrame=CFrame.new(0,9,0); advance(.3); equal(count(),4)
-- New character reference must reset follower springs even if the slot key remains unchanged.
local char=Instance.new("Model"); char.Parent=workspace
local newRoot=Instance.new("Part"); newRoot.Name="HumanoidRootPart"; newRoot.CFrame=CFrame.new(25,9,0); newRoot.Parent=char
local newHuman=Instance.new("Humanoid"); newHuman.Name="Humanoid"; raw[newHuman].p.Health=100; newHuman.Parent=char
raw[me].p.Character=char; advance(.3); equal(count(),4)
assert(names().Slot1_sproutling_Gold_crimson.EditionBadgeAnchor.Position.X>26)
raw[me].p.Character=meRoot.Parent; advance(.3); equal(count(),4)
-- Five remote owners with four pets each: nearest three get all four, capped 12 visible.
local remotes={}
for i=1,5 do
 local p,r=addPlayer("R"..i,844,390,2)
 raw[p].p.UserId=10+i
 r.CFrame=CFrame.new(i*8,9,0)
 visuals.follow(p,"leviathan",false); publish(p,{rare,rare,rare,rare})
 remotes[i]={p=p,r=r}
end
advance(.3); equal(count(),16)
local meshClones=0
for _,m in ipairs(visible:GetChildren()) do if m:FindFirstChild("FixtureSculptedClone") then meshClones+=1 end end
equal(meshClones,4)
for _,remote in ipairs(remotes) do remote.r.CFrame=CFrame.new(200,9,0) end
advance(.4); equal(count(),4)
advance(2)
for _,remote in ipairs(remotes) do Players.PlayerRemoving:Fire(remote.p); remote.p.Parent=nil end
advance(.2); equal(count(),4)
-- Existing skill effect path still animates exactly the first slot, even with four identical pets.
publish(me,{rare,rare,rare,rare}); advance(.3); equal(count(),4)
local activeModels=names()
visuals.skill("leviathan","SkillStart",Vector3.new(0,9,0),Vector3.new(0,9,5),{},me)
advance(.3)
assert(fakeMeshActions[activeModels.Slot1_leviathan_Gold_meteor]~=nil,"primary omitted skill")
for i=2,4 do assert(fakeMeshActions[activeModels["Slot"..i.."_leviathan_Gold_meteor"]]==nil,"secondary played primary skill") end
visuals.cancelSkill(me); advance(.2)
assert(fakeMeshActions[activeModels.Slot1_leviathan_Gold_meteor]==nil,"cancel did not clear primary skill")
publish(me,{gold,gold,diamond,prism}); advance(.3); equal(count(),4)
-- Four distinct expanded species use bounded native geometry, not renamed ducks.
local newSlots={copy("tidecrab","Normal","Normal"),copy("ray","meteor","Gold"),copy("nautilus","Normal","Diamond"),copy("oracle","eclipse","Prismatic")}
publish(me,newSlots); advance(.3); equal(count(),4)
for i,slot in ipairs(newSlots) do
 local model=assert(names()["Slot"..i.."_"..slot.species.."_"..slot.tier.."_"..slot.variant])
 local parts=0
 for _,part in ipairs(model:GetDescendants()) do
  if part:IsA("BasePart") then parts+=1; assert(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery) end
 end
 local budget=if slot.species=="nautilus" then 45 elseif slot.species=="oracle" then 37 else 32
 assert(parts>=9 and parts<=budget,slot.species)
end
local stable=created; advance(1); equal(created,stable)
publish(me,{gold,gold,diamond,prism}); advance(.3); equal(count(),4)
-- Legacy fallback and authoritative empty both work. Remove player and update old
-- metadata afterwards: disconnected watchers cannot resurrect the models.
local legacy,legacyRoot=addPlayer("Old",390,844,2); raw[legacy].p.UserId=99
legacyRoot.CFrame=CFrame.new(9,9,0); visuals.follow(legacy,"sproutling",true); advance(.3); equal(count(),5)
publish(legacy,{}); advance(.3); equal(count(),4)
Players.PlayerRemoving:Fire(legacy); publish(legacy,{gold}); advance(.3); equal(count(),4)
visuals.cleanup(me); publish(me,{gold,gold,diamond,prism}); advance(.3); equal(count(),0)
print("PetFollowers real module passed: four procedural copies, edition facets, no stable allocation, movement/respawn, remote and mesh fixture budgets, legacy and cleanup")
