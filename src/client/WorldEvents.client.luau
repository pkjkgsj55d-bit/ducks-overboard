-- Local decorative harbor phenomena. No camera/lighting mutations, no remotes,
-- no sound, no collision/querying, and no full-screen tint or flashing.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Layout=require(script.Parent:WaitForChild("HudLayout"))
local E=require(Rep:WaitForChild("Shared"):WaitForChild("WorldEvents"))
local state=Rep:WaitForChild("Dock"):WaitForChild("WorldEventState")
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
        local halo=part("Soft celestial halo",secondary,Vector3.new(24,24,24),Enum.PartType.Ball,.76)
        halo.Position=center
        local orb=part("Celestial disk",color,Vector3.new(16,16,16),Enum.PartType.Ball,.09)
        orb.Position=center
        if kind=="eclipse" then
            local core=part("Eclipse shadow",Color3.fromHex("263D57"),Vector3.new(13.5,13.5,13.5),Enum.PartType.Ball,0)
            core.Material=Enum.Material.SmoothPlastic
            core.Position=center+Vector3.new(3,-2,4)
        end
    end
    local count=if kind=="rain" then 10 elseif kind=="meteor" then 6 elseif kind=="stars" then 12 else 5
    for i=1,count do
        local size=if kind=="rain" then Vector3.new(.55,2.5,.55)
            elseif kind=="meteor" then Vector3.new(.48,4.8,.48) else Vector3.new(.95,.95,.95)
        local mote=part("Sky accent",if i%3==0 then secondary else color,size,
            if kind=="meteor" or kind=="rain" then Enum.PartType.Block else Enum.PartType.Ball,.34)
        local a=i*2.39996
        table.insert(motes,{part=mote,angle=a,phase=i*.137,radius=83+(i%4)*14})
    end
end
local function animate(event,t)
    local kind=event.kind
    for _,m in ipairs(motes) do
        local a=m.angle
        local x,z=math.cos(a)*m.radius,math.sin(a)*m.radius
        if kind=="rain" or kind=="meteor" then
            local p=(t/(if kind=="rain" then 5 else 8)+m.phase)%1
            local shift=if kind=="meteor" then 49*p else 5*p
            local at=Vector3.new(x+shift,88-52*p,z+shift*.34)
            m.part.CFrame=CFrame.new(at)*CFrame.Angles(0,0,if kind=="meteor" then -.66 else -.08)
            -- Soft visibility at the wrap, never a flash.
            m.part.Transparency=.27+.73*(1-math.sin(math.pi*p))
        else
            local drift=t*.035+m.phase*2*math.pi
            m.part.Position=Vector3.new(x+4*math.sin(drift),53+22*(m.phase%1)+2*math.cos(drift),z+4*math.cos(drift))
        end
    end
end
local connection=Run.RenderStepped:Connect(function()
    local now=workspace:GetServerTimeNow()
    local s=E.at(now)
    local active=state:GetAttribute("ActiveCycle")
    local event=if active==s.cycle then s.event else nil
    local cam=workspace.CurrentCamera
    local unobstructed=cam~=nil and cam.CameraType~=Enum.CameraType.Scriptable
        and player:GetAttribute("LocalPetPanelOpen")~=true
        and player:GetAttribute("LocalRescueJournalOpen")~=true
    card.Visible=event~=nil and unobstructed and fits
    if not event or not unobstructed then
        if folder then clear() end
        shownCycle=-1
        return
    end
    if shownCycle~=s.cycle then
        if folder then clear() end
        title.Text=event.name
        edge.Color=Color3.fromHex(event.color)
        emblem.BackgroundColor3=edge.Color
        shownCycle=s.cycle
    end
    -- Explicitly label the foundation until integration implements actual grants.
    local rewards=state:GetAttribute("RewardsWired")==true
    local variants=state:GetAttribute("VariantsWired")==true
    local rewardText=("%.2fx earned rewards"):format(event.multiplierBps/10000)
    local variantText=("Free hatch variant %.2f%%"):format(event.variantBps/100)
    local line=if rewards then rewardText elseif variants then variantText else "Weather only - perks not live"
    if caption.Text~=line then caption.Text=line end
    if player:GetAttribute("LowFX")==true then
        if folder then clear() end
        return
    end
    if not folder then build(event) end
    animate(event,now-s.startTime)
end)
script.Destroying:Connect(function()
    connection:Disconnect()
    clear()
    gui:Destroy()
end)
