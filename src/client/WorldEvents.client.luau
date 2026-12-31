-- Local decorative harbor phenomena. No camera/lighting mutations, no remotes,
-- no sound, no collision/querying, and no full-screen tint or flashing.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Layout=require(script.Parent:WaitForChild("HudLayout"))
local Presentation=require(script.Parent:WaitForChild("WeatherPresentation"))
local Shared=Rep:WaitForChild("Shared")
local E=require(Shared:WaitForChild("WorldEvents"))
local C=require(Shared:WaitForChild("Config"))
local Dock=Rep:WaitForChild("Dock")
local state=Dock:WaitForChild("WorldEventState")
local function make(parent,class,properties)
    local object=Instance.new(class)
    for k,v in pairs(properties) do object[k]=v end
    object.Parent=parent
    return object
end
local gui=make(player:WaitForChild("PlayerGui"),"ScreenGui",{
    Name="WorldEventLookout",ResetOnSpawn=false,DisplayOrder=2,
    ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,
})
local card=make(gui,"Frame",{
    Name="HarborWeather",AnchorPoint=Vector2.new(.5,0),
    Position=UDim2.new(.5,0,0,114),Size=UDim2.fromOffset(238,36),
    BackgroundColor3=Color3.fromHex("10263A"),BackgroundTransparency=.12,
    BorderSizePixel=0,Visible=false,Active=false,
})
make(card,"UICorner",{CornerRadius=UDim.new(0,10)})
local scale=make(card,"UIScale",{Scale=1})
local edge=make(card,"UIStroke",{Color=Color3.fromHex("6B91B2"),Thickness=1,Transparency=.3})
local emblem=make(card,"Frame",{
    Position=UDim2.fromOffset(13,10),Size=UDim2.fromOffset(16,16),
    BorderSizePixel=0,Rotation=45,BackgroundColor3=Color3.fromHex("B8B8FF"),
})
make(emblem,"UICorner",{CornerRadius=UDim.new(0,5)})
local title=make(card,"TextLabel",{
    Position=UDim2.fromOffset(41,2),Size=UDim2.fromOffset(189,18),
    BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,
    Font=Enum.Font.GothamBold,TextSize=14,TextColor3=Color3.fromHex("FFF8E4"),Text="",
})
local caption=make(card,"TextLabel",{
    Position=UDim2.fromOffset(41,20),Size=UDim2.fromOffset(189,14),
    BackgroundTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,
    Font=Enum.Font.Gotham,TextSize=11,TextColor3=Color3.fromHex("B8C8D5"),Text="",
})
local fits=true
local function resize()
    local v=gui.AbsoluteSize
    if v.X<24 or v.Y<24 then return end
    local placement=Layout.eventCard(v.X,v.Y)
    fits=placement.visible
    scale.Scale=placement.scale
    card.AnchorPoint=Vector2.new(placement.anchor,0)
    card.Position=UDim2.new(placement.anchor,placement.offset,0,placement.y)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()

local folder=nil
local motes={}
local shownCycle=-1
local function clear()
    if folder then folder:Destroy(); folder=nil end
    table.clear(motes)
end
local function part(name,color,size,shape,transparency)
    return make(folder,"Part",{
        Name=name,Size=size,Shape=shape,Material=Enum.Material.Neon,Color=color,
        Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,
        Transparency=transparency,
    })
end
local function build(event)
    clear()
    folder=make(workspace,"Folder",{Name="LocalHarborPhenomena"})
    local color,secondary=Color3.fromHex(event.color),Color3.fromHex(event.secondary)
    local kind=event.kind
    if kind=="moon" or kind=="sun" or kind=="eclipse" then
        local center=Vector3.new(-95,84,-112)
        local halo=part("Soft celestial halo",secondary,Vector3.new(30,30,30),Enum.PartType.Ball,.76)
        halo.Position=center
        local orb=part("Celestial disk",color,Vector3.new(20,20,20),Enum.PartType.Ball,.09)
        orb.Position=center
        if kind=="eclipse" then
            local core=part("Eclipse shadow",Color3.fromHex("263D57"),Vector3.new(17,17,17),Enum.PartType.Ball,0)
            core.Material=Enum.Material.SmoothPlastic
            core.Position=center+Vector3.new(3,-2,4)
        end
    end
    -- Previous accents were all distant and often entirely behind the camera. A
    -- modest local field plus distant sky details makes active weather unmistakable.
    local count=if kind=="rain" then 24 elseif kind=="meteor" then 16 elseif kind=="stars" then 20 else 14
    local nearCount=if kind=="rain" then 18 elseif kind=="meteor" then 8 elseif kind=="stars" then 12 else 8
    for i=1,count do
        local near=i<=nearCount
        local size=if kind=="rain" then Vector3.new(if near then .19 else .55,if near then 1.9 else 2.5,if near then .19 else .55)
            elseif kind=="meteor" then Vector3.new(.48,4.8,.48)
            else Vector3.new(if near then .45 else .95,if near then .45 else .95,if near then .45 else .95)
        local mote=part(if near then "Nearby sky accent" else "Distant sky accent",if i%3==0 then secondary else color,size,
            if kind=="meteor" or kind=="rain" then Enum.PartType.Block else Enum.PartType.Ball,.34)
        local a=i*2.39996
        table.insert(motes,{part=mote,angle=a,phase=i*.137,near=near,radius=if near then 10+(i%5)*3.8 else 83+(i%4)*14})
    end
end
local lastCenter
local function animate(event,t,hrp,dt)
    local kind=event.kind
    local center=hrp and hrp.Position or Vector3.new(0,9,0)
    if not lastCenter or (lastCenter-center).Magnitude>45 then lastCenter=center end
    lastCenter=lastCenter:Lerp(center,1-math.exp(-math.min(dt,.1)*4))
    for _,m in ipairs(motes) do
        local a=m.angle
        local x,z=math.cos(a)*m.radius,math.sin(a)*m.radius
        local base=if m.near then lastCenter else Vector3.zero
        if kind=="rain" or kind=="meteor" then
            local p=(t/(if kind=="rain" then 2.8 else 8)+m.phase)%1
            local shift=if kind=="meteor" then (if m.near then 13 else 49)*p else (if m.near then 2 else 5)*p
            local y=if m.near then (if kind=="rain" then 5+24*(1-p) else 11+25*(1-p)) else 88-52*p
            local at=base+Vector3.new(x+shift,y,z+shift*.34)
            m.part.CFrame=CFrame.new(at)*CFrame.Angles(0,0,if kind=="meteor" then -.66 else -.08)
            -- Soft visibility at the wrap, never a flash or screen-sized overlay.
            m.part.Transparency=(if m.near then .38 else .27)+(if m.near then .62 else .73)*(1-math.sin(math.pi*p))
        else
            local drift=t*.035+m.phase*2*math.pi
            local y=if m.near then 6+12*(m.phase%1)+1.5*math.cos(drift) else 53+22*(m.phase%1)+2*math.cos(drift)
            m.part.Position=base+Vector3.new(x+3*math.sin(drift),y,z+3*math.cos(drift))
        end
    end
end
local function danger(now,hrp)
    if not hrp then return false end
    local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if humanoid and C.feet(hrp,humanoid)<C.WaterLine then return true end
    local epoch=Dock:GetAttribute("Epoch")
    if type(epoch)~="number" then return false end
    local at=hrp.Position
    local lane,r=C.locate(at.X,at.Z)
    if r<=C.Bank then return false end
    local distance=C.wave(now-epoch,lane)
    local dir=C.Lanes[lane]
    local velocity=hrp.AssemblyLinearVelocity
    local impact=C.contact(distance,r,velocity.X*dir.x+velocity.Z*dir.z)
    return impact~=nil and impact<1.45
end
local neutral=Color3.fromHex("6B91B2")
local connection=Run.RenderStepped:Connect(function(dt)
    local now=workspace:GetServerTimeNow()
    local mode=Presentation.card(E,now,state:GetAttribute("ActiveCycle"),
        state:GetAttribute("RewardsWired")==true,state:GetAttribute("VariantsWired")==true)
    local cam=workspace.CurrentCamera
    local hrp=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local showCard,showFX=Presentation.visibility(cam~=nil,cam~=nil and cam.CameraType==Enum.CameraType.Scriptable,
        player:GetAttribute("LocalPetPanelOpen")==true or player:GetAttribute("LocalUpgradeOpen")==true,player:GetAttribute("LocalRescueJournalOpen")==true,
        gui.Parent:FindFirstChild("HatchCinema")~=nil,player:GetAttribute("SecretObbyActive")==true,
        danger(now,hrp),fits,player:GetAttribute("LowFX")==true)
    card.Visible=showCard
    if title.Text~=mode.title then title.Text=mode.title end
    if caption.Text~=mode.caption then caption.Text=mode.caption end
    local color=if mode.active then Color3.fromHex(mode.event.color) else neutral
    edge.Color=color; emblem.BackgroundColor3=color
    edge.Thickness=if mode.active then 2 else 1
    edge.Transparency=if mode.active then .12 else .45
    if not mode.active then
        if folder then clear() end
        shownCycle=-1; lastCenter=nil
        return
    end
    if shownCycle~=mode.cycle then
        if folder then clear() end
        shownCycle=mode.cycle; lastCenter=nil
    end
    if not showFX then
        -- Keep existing active geometry pooled while urgent/UI/LowFX takes priority,
        -- then resume without recreating it every wave. Inactivity destroys the pool.
        if folder then folder.Parent=nil end
        return
    end
    if not folder then build(mode.event) end
    if folder.Parent~=workspace then folder.Parent=workspace end
    animate(mode.event,now-mode.startTime,hrp,dt)
end)
script.Destroying:Connect(function()
    connection:Disconnect()
    clear()
    gui:Destroy()
end)
