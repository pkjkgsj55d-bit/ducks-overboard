-- Exercise the actual follower and preview builders, including the live upgrade
-- from parts to exported sculpts. Expose private helpers only in this fixture.
VERBOSE=false
local me=addPlayer("Coats",1366,768,2)
local gui=Instance.new("ScreenGui")
gui.Parent=me.PlayerGui
local parent={}
function parent:WaitForChild(n)
    if n=="PetData" then return self end
    assert(SRC[n],"missing source "..n)
    return {__mod=n,Parent=self}
end
local ctx={player=me,cache={HatchCinema={prepare=function() end}}}
local source,count=SRC.PetVisuals:gsub("return visuals%s*$","return visuals,buildSlot,pose")
assert(count==1,"PetVisuals fixture hook failed")
local chunk=assert(loadstring(source,"PetVisuals"))
local env=envFor(ctx,"PetVisuals",{Parent=parent})
env.os={clock=function() return clock end}
setfenv(chunk,env)
context=ctx
local visuals,buildSlot,pose=chunk()
context=nil
local catalog,meshes=ctx.cache.PetCatalog.Pets,ctx.cache.PetMeshes

-- The native coat is authored independently of the rarity and UI accent.
-- Pin one visible swatch and a silhouette minimum per catalog species.
local native={
    sproutling={"76C979",11}, lantern={"FFD36A",11}, comet={"72ADF7",10}, gull={"E5E9F1",11},
    tidecrab={"55C9C1",16}, ray={"C179FF",10},
    leviathan={"17264F",50,"Metal"}, jackal={"202630",20,"Metal"},
    moth={"1F2639",30,"Metal"}, hydra={"3B535F",20,"Metal"},
    oracle={"382747",31,"Metal","OracleShell"}, nautilus={"BB762E",41,"Metal","NautilusShell"},
    frostbell={"213253",41,"SmoothPlastic","FrostbellCoat"},
}
local nativeOnly={tidecrab=true,ray=true,frostbell=true}
local function same(a,b)
    return math.max(math.abs(a.R-b.R),math.abs(a.G-b.G),math.abs(a.B-b.B))<1e-6
end
local function parts(model)
    local list={}
    for _,p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") then table.insert(list,p) end
    end
    return list
end
local function checkNative(id,list)
    local ref=assert(native[id],id.." needs a native artwork reference")
    assert(#list>=ref[2],id.." missing native detail")
    local match=false
    for _,p in ipairs(list) do
        assert(not p:IsA("MeshPart"),id.." native path used a mesh")
        if (not ref[4] or p.Name==ref[4]) and same(p.Color,Color3.fromHex(ref[1]))
            and p.Material==Enum.Material[ref[3] or "SmoothPlastic"] and p.Transparency<.98 then match=true end
    end
    assert(match,id.." missing native coat swatch "..ref[1])
    if id~="frostbell" then return end
    local details={
        FrostbellHead={"213253",1}, FrostbellFace={"FFF1CE",2}, FrostbellWing={"213253",2},
        FrostbellCap={"C51E42",1}, FrostbellStitch={nil,6}, FrostbellBrim={"FFF9F1",1},
        FrostbellPom={"FFF9F1",1}, FrostbellScarf={"C51E42",1}, FrostbellBell={"FFC049",1,"Metal"},
        FrostbellFoot={"FFC049",2}, FrostbellBill={"FFC049",1}, FrostbellWingEdge={"8DE7FA",2},
    }
    for _,p in ipairs(list) do
        local d=details[p.Name]
        if d then
            assert(not d[1] or same(p.Color,Color3.fromHex(d[1])),p.Name.." wrong coat")
            assert(p.Material==Enum.Material[d[3] or "SmoothPlastic"],p.Name.." wrong material")
            d[2]-=1
        end
    end
    for name,d in pairs(details) do assert(d[2]==0,name.." wrong count") end
    assert(same(catalog[id].color,Color3.fromHex("213253")),"Frostbell catalog mismatch")
end
local function checkSculpt(id,list)
    local export=assert(ctx.cache[id:sub(1,1):upper()..id:sub(2)],id.." missing exported palette")
    assert(#list==#export.pieces and #list>1,id.." incomplete sculpt")
    for i,p in ipairs(list) do
        local entry=export.pieces[i]
        local look=assert(export.looks[entry[2]])
        assert(p:IsA("MeshPart") and p.Name==entry[2],id.." wrong sculpt part "..i)
        assert(same(p.Color,Color3.fromHex(look.color)) and p.Material==Enum.Material[look.material],
            id.." incorrect exported appearance "..p.Name)
        -- White part tints often carry their entire coat in vertex colours.
        local g=assert(raw[p].geo)
        assert(#g.v==entry[5] and #g.f==entry[6] and #g.c>0,id.." missing painted geometry "..p.Name)
        for _,face in ipairs(g.f) do
            assert(face.c and #face.c==3,id.." unpainted face "..p.Name)
        end
    end
end

-- Preserve creation order: several independent body parts share the same
-- name. The follower appends edition decorations after its base geometry.
local function capture(list)
    local expected={}
    for i,p in ipairs(list) do
        expected[i]={name=p.Name,class=p.ClassName,color=p.Color,material=p.Material,geo=raw[p].geo}
    end
    return expected
end
local function compare(label,list,expected)
    assert(#list==#expected,label.." part count")
    for i,p in ipairs(list) do
        local ref=expected[i]
        local key=label.." "..ref.name.." #"..i
        assert(ref.name==p.Name and ref.class==p.ClassName,key.." geometry changed")
        assert(same(ref.color,p.Color),key.." hue changed")
        assert(ref.material==p.Material,key.." material changed")
        assert(raw[p].geo==ref.geo,key.." baked colour data changed")
        assert(p.Position.Magnitude<20 and p.CFrame.RightVector.Magnitude>.99,key.." invalid pose")
    end
end
local function mount(id,variant,animated)
    local view=Instance.new("ViewportFrame")
    view.Size=UDim2.fromOffset(112,126)
    view.Parent=gui
    setSize(view,112,126)
    local stop=visuals.mountPreview(view,id,animated,112/126,variant)
    return function() return parts(assert(view.PetPreviewWorld:FindFirstChild(id))) end,
        function() stop();view:Destroy() end
end
local function verify(id,sculpt,normal,slime)
    local label=id..(if sculpt then " sculpt" else " native")
    local original,tinted=normal(),slime()
    if sculpt then checkSculpt(id,original) else checkNative(id,original) end
    local base,gel=capture(original),capture(tinted)
    assert(#base==#gel,label.." incomplete slime preview")
    local changed=0
    for i,x in ipairs(base) do
        local y=gel[i]
        assert(x.name==y.name and x.material==y.material and x.geo==y.geo,label.." slime replaced "..x.name)
        if not same(x.color,y.color) then changed+=1 end
    end
    assert(changed>0,label.." slime preview identical to normal")
    for _,variant in ipairs({"slime","Normal"}) do
        local slot={id=id,index=1,desc={tier="Normal",variant=variant}}
        buildSlot(slot,sculpt,true)
        local pet=slot.pet
        local expected=if variant=="slime" then gel else base
        local core={}
        for i,x in ipairs(if pet.mesh then pet.mesh.pieces else pet.parts) do core[i]=x.part end
        local key=label.." "..variant
        compare(key.." follower",core,expected)
        local t=0
        for _,clip in ipairs({"Idle","Move","Hatch","Skill"}) do
            local wings={}
            for _,fraction in ipairs({0,.32,.61,.87,1}) do
                t+=.14
                local action=if clip=="Hatch" or clip=="Skill" then {clip,fraction} else nil
                pose(pet,CFrame.identity,t,clip=="Move",action)
                compare(key.." "..clip,core,expected)
                if id=="frostbell" then
                    -- Measure each wing against the body to exclude whole-pet bobbing.
                    local body=pet.model.FrostbellCoat.CFrame:Inverse()
                    for _,p in ipairs(core) do
                        if p.Name~="FrostbellWing" then continue end
                        local y=(body*p.CFrame).Y
                        local range=wings[p] or {y,y}
                        wings[p]={math.min(range[1],y),math.max(range[2],y)}
                    end
                end
            end
            for _,range in pairs(wings) do
                assert(range[2]-range[1]>(if clip=="Idle" then .008 else .12),key.." frozen wing in "..clip)
            end
        end
        local frames=pose(pet,CFrame.identity,t+.1,false,nil,nil,{})
        assert(#frames==#core,key.." missing gallery frames")
        compare(key.." plinth",core,expected)
        pet.model:Destroy()
    end
    compare(label.." normal after slime",normal(),base)
    compare(label.." slime after normal",slime(),gel)
end

local ids={}
for id in pairs(catalog) do table.insert(ids,id) end
table.sort(ids)
for id in pairs(native) do assert(catalog[id],id.." absent from catalog") end
local sculpts=0
for _,id in ipairs(ids) do
    local normal,stopNormal=mount(id,"Normal",false)
    local slime,stopSlime=mount(id,"slime",true)
    verify(id,false,normal,slime)
    local initial=capture(slime())
    if not nativeOnly[id] then
        for _=1,500 do if meshes.get(id) then break end; step(1/30) end
        assert(meshes.get(id),id.." sculpt unavailable")
        sculpts+=1
    end
    for _=1,12 do step(1/30) end
    if nativeOnly[id] then compare(id.." animated portrait",slime(),initial)
    else verify(id,true,normal,slime) end
    stopNormal();stopSlime()
end
assert((live or 0)==0,"editable mesh leaked")
print("PASS pet coats",#ids,"native species",sculpts,"sculpt upgrades, normal/slime portraits, follower poses and gallery frames")
