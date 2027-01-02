-- Presentation only. The server chose the result before this view was created.
local Catalog=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetCatalog"))
local EggIdentity=require(script.Parent:WaitForChild("EggIdentity"))
local hex=Color3.fromHex
local ink,cream,red=hex("0B0A17"),hex("FFF4E4"),hex("FF364A")
local tint={Common=hex("F0DEB7"),Uncommon=hex("78E6AE"),Rare=hex("71BFFF"),Epic=hex("DE9BFF"),
    Legendary=hex("FFE09C"),Mythic=hex("E891FF"),Secret=hex("FFC477")}
local function smooth(x) x=math.clamp(x,0,1);return x*x*(3-2*x) end

-- One unique model per card, never more than five. Use the actual pre-hatch
-- odds to exclude locked-out pets. Display order cannot affect rewards.
local function lineup(egg,spec)
    local weights={}
    for _,row in ipairs(spec.eggOdds or egg.pool) do
        if type(row.weight)=="number" and row.weight>0 then weights[row.id]=row.weight end
    end
    local eligible,seen={},{}
    for _,row in ipairs(egg.pool) do
        if weights[row.id] and not seen[row.id] and Catalog.Pets[row.id] then
            seen[row.id]=true
            table.insert(eligible,row.id)
        end
    end
    local ids={}
    while #ids<5 and #eligible>0 do
        local j=1+math.floor(os.clock()*7+#ids*2.618)%#eligible
        table.insert(ids,table.remove(eligible,j))
    end
    return ids
end

return function(parent,egg,ui,spec,cleanups)
    local make,box,label,stroke=ui.make,ui.box,ui.label,ui.stroke
    local ids=lineup(egg,spec)
    if #ids==0 then for i,row in ipairs(egg.pool) do if i<=5 then table.insert(ids,row.id) end end end
    local _,trim=EggIdentity.colors(egg)
    local holder=box(parent,"EggRoll",ink,.5,.5,1,1)
    make(holder,"UIGradient",{Color=ColorSequence.new(ink:Lerp(trim,.17),ink),Rotation=90})
    local track=box(holder,"Rail",ink,.5,.5,1,1)
    track.BackgroundTransparency=.3
    track.ClipsDescendants=true
    local slots={}
    local disposers={}
    local function clear()
        if not disposers then return end
        for _,dispose in ipairs(disposers) do pcall(dispose) end
        disposers=nil
    end
    table.insert(cleanups,clear)
    local function view(parent,name,x,y,w,h)
        return make(parent,"ViewportFrame",{Name=name,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(x,y),
            Size=UDim2.fromScale(w,h),BackgroundTransparency=1})
    end
    for i,id in ipairs(ids) do
        local pet=Catalog.Pets[id]
        local color=tint[pet.rarity] or cream
        local card=box(track,"EggCard",ink:Lerp(pet.color,.24),.5,.5,1,1,.095)
        stroke(card,color,1,.42)
        make(card,"UIGradient",{Color=ColorSequence.new(cream,hex("544F7B")),Rotation=90})
        local portrait=view(card,"Portrait",.5,.36,.92,.66)
        local variant=nil
        portrait:SetAttribute("PetId",id)
        portrait:SetAttribute("Variant",variant or "Normal")
        local clean=spec.mountPet(portrait,id,variant)
        if type(clean)=="function" then table.insert(disposers,clean) end
        label(card,"Companion",pet.name,cream,.5,.763,.94,.134)
        label(card,"Tier",string.upper(pet.rarity),color,.5,.903,.89,.095)
        slots[i]=card
    end
    local selector=box(holder,"Selector",cream,.5,.5,.1,.1,.10)
    selector.BackgroundTransparency=1
    local border=stroke(selector,cream,2,.02)
    for _,y in ipairs({0,1}) do box(selector,"Pin",cream,.5,y,.10,.08,.1).Rotation=45 end
    local title=label(holder,"RollTitle",string.upper(egg.name)..(if spec.preview then "  /  PREVIEW" else ""),cream,.5,.5,.65,.12)
    local icon=view(holder,"EggIcon",.5,.5,.1,.1)
    icon:SetAttribute("EggId",egg.id)
    local cleanEgg=EggIdentity.mount(icon,egg)
    if type(cleanEgg)=="function" then table.insert(disposers,cleanEgg) end
    local wash=box(holder,"LockWash",ink,.5,.5,1,1)
    local iris=box(holder,"Iris",ink,.5,.5,1,1,.5)
    iris.BackgroundTransparency=1
    local rim=stroke(iris,ink,6,.04)
    local winnerColor=trim
    return function(f,w,h)
        holder.Visible=f<107
        if not holder.Visible then clear();return end
        local safe=math.max(1,h-58)
        local pitch=math.min(w*.296,safe*.39)
        local center=safe*.563
        local height=pitch*1.28
        track.Position=UDim2.fromOffset(w/2,center)
        track.Size=UDim2.fromOffset(math.min(w,pitch*math.max(1.09,#ids-1)),height*1.17)
        -- Slow launch, high-speed coast, eased braking and a short elastic stop.
        local t=math.clamp((f-2)/68,0,1)
        local remaining=(1-t)^3*(1+3*t)
        local offset=if #ids==1 then 0 else (#ids*2+.66)*remaining+.42*(1-smooth((f-70)/10))
        for i,card in ipairs(slots) do
            local x=(i-1+offset+#ids/2)%#ids-#ids/2
            local focus=smooth(1-math.abs(x))
            local size=pitch*(.86+.16*focus)
            card.Position=UDim2.new(.5,pitch*x,.5,0)
            card.Size=UDim2.fromOffset(size,size*1.28)
            card.ZIndex=if focus>.5 then 2 else 1
        end
        selector.Position=UDim2.fromOffset(w/2,center)
        selector.Visible=false -- no early winner selection; actual award is at frame603
        selector.Size=UDim2.fromOffset(pitch*1.045,height*1.05)
        border.Color=cream:Lerp(winnerColor,smooth((f-65)/15))
        border.Thickness=2+2*math.sin(math.pi*smooth((f-67)/20))
        local width=math.min(w*.74,pitch*2.65)
        local y=center-height*.75
        title.Position=UDim2.fromOffset(w/2+pitch*.13,y)
        title.Size=UDim2.fromOffset(width,pitch*.183)
        icon.Size=UDim2.fromOffset(pitch*.37,pitch*.37)
        icon.Position=UDim2.fromOffset(w/2-width*.5-pitch*.075,y)
        wash.BackgroundTransparency=1-smooth((f-88)/15)
        iris.Visible=f>=86
        local d=math.sqrt(w*w+h*h)*(1.10-smooth((f-86)/18))+.08*pitch
        iris.Size=UDim2.fromOffset(d,d)
        iris.Position=UDim2.fromOffset(w/2,center)
        rim.Color=ink:Lerp(red,smooth((f-91)/11))
    end
end
