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
-- Local slime edition gets a tint plus five compact sculpted ornaments;
-- normal and remote clones remain unaffected/cheaper.
local slime=copy("sproutling","slime","Normal")
local normal=copy("sproutling","Normal","Normal")
visuals.follow(me,"sproutling",false);publish(me,{slime,normal});advance(.3)
local localSlime=assert(names().Slot1_sproutling_Normal_slime)
local regular=assert(names().Slot2_sproutling_Normal_Normal)
equal(marked(localSlime,"JellyCrown"),1);equal(marked(localSlime,"JellyDrip"),2);equal(marked(localSlime,"JellyPearl"),2)
equal(marked(regular,"JellyCrown"),0)
local function edition(model)
    for _,d in ipairs(model:GetDescendants()) do
        if d.Name=="CompanionEdition" then return d:FindFirstChildOfClass("TextLabel") end
    end
end
local badge=assert(edition(localSlime))
assert(badge.Text=="SLIME" and badge.Font==Enum.Font.FredokaOne and badge.TextStrokeTransparency==.12 and badge.BackgroundTransparency==1,"actual edition label style and text")
assert(not edition(regular),"base pet has no extra badge")
local function colors(m)
 local t={}
 for _,o in ipairs(m:GetDescendants()) do if o:IsA("BasePart") and not o.Name:match("^Jelly") then table.insert(t,o.Color) end end
 return t
end
local a,b=colors(localSlime),colors(regular)
local changed=false
for i,c in ipairs(b) do if a[i] and a[i]~=c then changed=true end end
assert(changed,"actual clone tint")
local remote,r=addPlayer("Remote",844,390,2);raw[remote].p.UserId=2
r.CFrame=CFrame.new(6,9,0)
visuals.follow(remote,"sproutling",false);publish(remote,{slime});advance(.3)
local countGel=0
for _,m in ipairs(visible:GetChildren()) do countGel+=marked(m,"JellyCrown") end
equal(countGel,1)
local before=created;advance(1);equal(created,before)
me:SetAttribute("LowFX",true);advance(.3)
equal(marked(localSlime,"JellyCrown"),1)
-- Actual viewport tint uses a different clone.
local gui=Instance.new("ScreenGui");gui.Parent=me.PlayerGui
local aView,bView=Instance.new("ViewportFrame"),Instance.new("ViewportFrame")
aView.Parent=gui;bView.Parent=gui
local ca=visuals.mountPreview(aView,"sproutling",false,1,"slime")
local cb=visuals.mountPreview(bView,"sproutling",false,1)
local va,vb=colors(aView.PetPreviewWorld),colors(bView.PetPreviewWorld)
local different=false;for i,c in ipairs(vb) do if va[i] and va[i]~=c then different=true end end
assert(different,"variant actual preview tint")
ca();cb();visuals.cleanup(me);visuals.cleanup(remote);advance(.2)
equal(count(),0)
print("PASS slime local clone tint and five gel ornaments, normal untouched, remote low-cost, viewport tint, LowFX/lifecycle")
