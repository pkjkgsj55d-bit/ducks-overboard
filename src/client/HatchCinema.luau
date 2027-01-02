-- Owner-only eclipse. Source beats use frame numbers at 30 fps. No change to the gameplay camera.
local AssetService=game:GetService("AssetService")
local Players=game:GetService("Players")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local Art=require(script.Parent:WaitForChild("HatchArt"))
local catalog=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetCatalog"))
local EggIdentity=require(script.Parent:WaitForChild("EggIdentity"))
local buildArena=require(script.Parent:WaitForChild("EclipseArena"))
local buildReel=require(script.Parent:WaitForChild("EclipseReel"))
local buildSky=require(script.Parent:WaitForChild("EclipseSky"))
local Cinema={Length=696/30,Reveal=603/30}
local hex=Color3.fromHex
local white,black=Color3.new(1,1,1),hex("06050C")
local sin,cos,pi,clamp=math.sin,math.cos,math.pi,math.clamp
local V2,Scale,Offset=Vector2.new,UDim2.fromScale,UDim2.fromOffset
local function ramp(t,a,b)
    local x=clamp((t-a)/(b-a),0,1)
    return x*x*(3-2*x)
end
local function between(t,a,b,c,d) return ramp(t,a,b)*(1-ramp(t,c,d)) end

-- Paint in the background, a few milliseconds a frame. Until a texture is ready it stays invisible.
local pictures,started={},false
function Cinema.prepare()
    if started then return end
    started=true
    task.spawn(function()
        local slice=os.clock()
        local function pause()
            if os.clock()-slice>.0025 then
                task.wait()
                slice=os.clock()
            end
        end
        for _,name in ipairs({"nebula","flare","ring","linesA"}) do
            local image
            local ok,problem=pcall(function()
                local size=if name=="cracks" or name=="nebula" then 512 else 384
                local pixels=Art.paint(name,size,pause)
                image=AssetService:CreateEditableImage({Size=V2(size,size)})
                assert(image,"image memory")
                image:WritePixelsBuffer(Vector2.zero,V2(size,size),pixels)
                local content=Content.fromObject(image)
                local result,small=AssetService:CreateDataModelContentAsync(content)
                if result==Enum.CreateContentResult.Success then
                    pictures[name]=small
                    image:Destroy()
                else
                    pictures[name]=content
                end
            end)
            if not ok then
                if image then image:Destroy() end
                warn("[Ducks] Hatch art unavailable, using simple shapes:",problem)
                return
            end
        end
    end)
end

local function make(parent,class,props)
    local i=Instance.new(class)
    for k,v in pairs(props) do i[k]=v end
    i.Parent=parent
    return i
end
local function sound(file,speed,volume)
    if player:GetAttribute("PetMuted")==true then return nil end
    local s=make(workspace,"Sound",{SoundId="rbxasset://sounds/"..file,PlaybackSpeed=speed,Volume=volume})
    s:Play()
    Debris:AddItem(s,4)
    return s
end
-- scope lists everything a scene has touched, so it can be undone from any point, even half built.
local function release(scope)
    for _,clean in ipairs(scope.cleanups) do pcall(clean) end
    for _,s in ipairs(scope.sounds) do if s.Parent then s:Destroy() end end
    for _,other in ipairs(scope.hidden) do if other.Parent then other.Enabled=true end end
    if scope.gui then scope.gui:Destroy() end
end

local cream,rose=hex("FFF0DF"),hex("FF9399")
local function box(parent,name,color,x,y,w,h,r)
    local a=make(parent,"Frame",{Name=name,AnchorPoint=V2(.5,.5),Position=Scale(x,y),Size=Scale(w,h),
        BorderSizePixel=0,BackgroundColor3=color})
    if r then make(a,"UICorner",{CornerRadius=UDim.new(r,0)}) end
    return a
end
local function stroke(obj,color,size,alpha)
    return make(obj,"UIStroke",{Thickness=size,Color=color,Transparency=alpha})
end
local function label(parent,name,str,color,x,y,w,h)
    local a=make(parent,"TextLabel",{Name=name,AnchorPoint=V2(.5,.5),Position=Scale(x,y),Size=Scale(w,h),
        BackgroundTransparency=1,Text=str,TextColor3=color,TextScaled=true,Font=Enum.Font.GothamBold})
    stroke(a,black,1,.34)
    return a
end
local beats={
    {82,"volume_slider.ogg",.85,.16},{106,"action_falling.mp3",.54,.10},
    {211,"impact_water.mp3",.38,.17},{253,"action_falling.mp3",.68,.15},
    {348,"impact_water.mp3",.48,.15},{418,"action_jump.mp3",.58,.14},
    {532,"action_falling.mp3",.49,.19},{603,"impact_water.mp3",.62,.31},
    {642,"volume_slider.ogg",1.42,.18},
}
local function compose(spec,scope)
    Cinema.prepare()
    local host=player:WaitForChild("PlayerGui")
    local gui=make(host,"ScreenGui",{Name="HatchCinema",ResetOnSpawn=false,DisplayOrder=3,
        ScreenInsets=Enum.ScreenInsets.None,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    scope.gui=gui
    for _,name in ipairs({"Lookout","Sprint","Stamina"}) do
        local other=host:FindFirstChild(name)
        if other and other.Enabled then other.Enabled=false;table.insert(scope.hidden,other) end
    end
    local images={}
    local function art(parent,name,color)
        local item=make(parent,"ImageLabel",{Name=name,BackgroundTransparency=1,ImageColor3=color,AnchorPoint=V2(.5,.5),
            Position=Scale(.5,.5),Size=Scale(1,1),Visible=false})
        images[item]=name
        return item
    end
    local ui={make=make,box=box,label=label,stroke=stroke,art=art}
    local egg=assert(spec.eggId and catalog.eggById(spec.eggId),"Missing or unknown source egg")
    local shell,trim=EggIdentity.colors(egg)
    local glow=({Common=hex("EED8AE"),Uncommon=hex("7EF7C6"),Rare=hex("67CFFF"),Epic=hex("DB9DFF"),
        Legendary=hex("FFD166"),Mythic=hex("EF9FFF"),Secret=hex("FFAB5B")})[spec.rarity] or cream
    gui:SetAttribute("EggId",egg.id)
    local sky=buildSky(gui,ui,trim)
    local reel=buildReel(gui,egg,ui,spec,scope.cleanups)
    local arena=buildArena(gui,shell,trim,egg)
    local sparks={}
    for i=1,38 do
        local piece=box(gui,"Ember",if i%4==0 then cream else rose,.5,.5,0,0,.14)
        piece.ZIndex=4
        sparks[i]=piece
    end
    local lines=art(gui,"linesA",rose)
    lines.ZIndex=4
    local ring=box(gui,"Shockwave",white,.5,.5,0,0,.5)
    ring.ZIndex=5;ring.BackgroundTransparency=1
    local outline=stroke(ring,cream,2,0)
    local halo=art(gui,"ring",trim);halo.ZIndex=5
    local flash=box(gui,"Impact",hex("FFE7D8"),.5,.5,1,1)
    flash.ZIndex=7
    local hero=make(gui,"ViewportFrame",{Name="AwardedPet",AnchorPoint=V2(.5,.5),Position=Scale(.5,.50),
        Size=Offset(320,320),BackgroundTransparency=1,ZIndex=6,Visible=false})
    hero:SetAttribute("PetId",spec.id)
    hero:SetAttribute("Variant",spec.variant or "Normal")
    local card=box(gui,"Result",black:Lerp(glow,.16),.5,.81,.6,.18,.12)
    card.ZIndex=8
    stroke(card,glow,1.5,.13)
    make(card,"UIGradient",{Color=ColorSequence.new(white,hex("554361")),Rotation=90})
    local tag=box(card,"Seal",glow:Lerp(black,.52),.86,.02,.26,.28,.5)
    tag.Rotation=9
    stroke(tag,cream,1,.08)
    label(tag,"Tier",string.upper(spec.rarity),white,.5,.5,.85,.69)
    label(card,"Event","—  E C L I P S E  —",glow,.5,.19,.61,.15)
    label(card,"Companion",string.upper(spec.name),white,.5,.49,.94,.35)
    local edition=if spec.variant and spec.variant~="Normal" then string.upper(spec.variant).."  •  " else ""
    label(card,"Source",if spec.preview then "PREVIEW  •  NO REWARD" else edition..string.upper(egg.name),cream,.5,.82,.88,.145)
    local caption=label(gui,"Caption","",cream,.5,.83,.8,.03)
    caption.ZIndex=8
    local top=box(gui,"TopMatte",black,.5,0,1,0)
    local bottom=box(gui,"BottomMatte",black,.5,1,1,0)
    top.ZIndex=9;bottom.ZIndex=9
    local mounted=false
    local beat=1
    local stopped=false
    local scene={}
    function scene.stop()
        if stopped then return end
        stopped=true
        release(scope)
    end
    function scene.update(t)
        if stopped then return end
        local f=t*30
        if f>=696 then scene.stop();return end
        local w,h=math.max(1,gui.AbsoluteSize.X),math.max(1,gui.AbsoluteSize.Y)
        local safe=math.max(1,h-58);local side=math.min(w,safe)
        for item,name in pairs(images) do
            if pictures[name] then
                item.ImageContent=pictures[name]
                item.Visible=true
                images[item]=nil
            end
        end
        while beats[beat] and beats[beat][1]<=f do
            local cue=beats[beat];beat+=1
            if f-cue[1]<6 then
                local s=sound(cue[2],cue[3],cue[4])
                if s then table.insert(scope.sounds,s) end
            end
        end
        sky(f,w,h)
        reel(f,w,h)
        arena(t,w/h)
        local bar=.126*between(f,99,117,611,645)
        top.Size=Scale(1,2*bar);bottom.Size=top.Size
        caption.Visible=(f>=120 and f<188) or (f>=484 and f<545)
        if caption.Visible then
            local rising=f<188
            caption.Text=if rising then "T H E   B L O O D   M O O N   R I S E S" else "I T   A W A K E N S"
            caption.Position=Offset(w*.5,if rising then math.min(h*.825,safe-12) else h*.175)
            caption.TextTransparency=1-(if rising then between(f,120,132,167,188) else between(f,484,493,528,545))
            caption.Size=Offset(math.min(w*.88,side*.84),math.max(12,side*.027))
        end
        local charge=ramp(f,532,603)
        local burst=ramp(f,603,644)
        local fade=ramp(f,625,672)
        local diameter=side*(.16+1.3*(1-(1-burst)^2))
        ring.Visible=f>=603 and f<644
        ring.Size=Offset(diameter,diameter)
        outline.Color=cream:Lerp(glow,burst);outline.Transparency=burst
        outline.Thickness=math.max(1,side*.023*(1-burst))
        halo.Size=Offset(diameter*1.24,diameter*1.24)
        halo.ImageTransparency=if f<603 then 1 else burst
        lines.Size=Offset(side*1.7,side*1.7)
        lines.ImageTransparency=1-.37*charge*(1-burst)
        lines.Rotation=f*.16
        flash.BackgroundTransparency=if f<603 then 1 else .12+.88*ramp(f,603,625)
        for i,p in ipairs(sparks) do
            p.Visible=f>=250 and f<675
            if p.Visible then
                if f>=603 then p.BackgroundColor3=if i%4==0 then cream else glow end
                local angle=i*2.4+.006*f
                local radius=if f<603 then .10+.57*((i*.3819+f*.002)%1) else (.04+burst*(.48+i%9*.069))
                local size=side*(.003+.0017*(i%4))*(1+charge+2*burst)
                p.Size=Offset(size,size)
                p.Position=UDim2.new(.5,cos(angle)*side*radius,.5,sin(angle)*side*radius+side*.12*burst^2)
                p.Rotation=i*76+f*1.3
                p.BackgroundTransparency=clamp(.68-.52*charge+.15*sin(i+f*.12)+fade,0,1)
            end
        end
        -- Mount once under the charge so the actual awarded variant is ready on impact.
        if not mounted and f>=540 then
            mounted=true
            local clean=spec.mount(hero)
            if type(clean)=="function" then table.insert(scope.cleanups,clean) end
        end
        hero.Visible=f>=603
        if hero.Visible then
            local size=side*(.14+.41*ramp(f,603,635)-.13*ramp(f,636,665))
            hero.Size=Offset(size,size)
            hero.Position=Offset(w*.5,h*.5+(.415*safe-h*.5)*ramp(f,607,650)+side*.009*sin(t*4))
        end
        card.Visible=f>=640
        local enter=ramp(f,640,654)
        local cardH=math.min(safe*.24,math.max(84,side*.195))
        card.Size=Offset(math.min(w*.87,math.max(280,side*.82)),cardH)
        card.Position=Offset(w*.5,safe*.82+cardH*.19*(1-enter)-side*.013*sin(enter*pi))
    end
    scene.update(0)
    return scene
end
function Cinema.play(spec)
    local scope={cleanups={},sounds={},hidden={}}
    local ok,result=pcall(compose,spec,scope)
    if ok then return result end
    release(scope)
    error(result,0)
end
return Cinema
