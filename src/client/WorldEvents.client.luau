-- Local decorative harbor phenomena. No camera/lighting mutations, no remotes,
-- no sound, no collision/querying, and no full-screen tint or flashing.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local UI=require(script.Parent:WaitForChild("ContextualHud"))
local Layout=require(script.Parent:WaitForChild("HudLayout"))
local Presentation=require(script.Parent:WaitForChild("WeatherPresentation"))
local Shared=Rep:WaitForChild("Shared")
local E=require(Shared:WaitForChild("WorldEvents"))
local C=require(Shared:WaitForChild("Config"))
local hasHub,Hub=pcall(function() return require(Shared.MapExpansionPolicy) end)
local hasHazard,Hazard=pcall(function() return require(Shared.Main1HazardRules) end)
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
local edge=UI.card(card,"86DFF1")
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
UI.label(title,true);UI.label(caption,false)
local fits=true
local slimeFits=true
-- A dedicated alert laid out inside the game's safe area. On desktop keep the
-- left chat lane and the middle mission card free. Phones reuse the HUD slot.
local lime=Color3.fromHex("CBFF54")
local jade=Color3.fromHex("55F39B")
local ink=Color3.fromHex("082F33")
local U=UDim2.fromOffset
local function blob(parent,name,color,x,y,w,h,radius,alpha)
    local piece=make(parent,"Frame",{
        Name=name,Position=U(x,y),Size=U(w,h),BackgroundColor3=color,
        BackgroundTransparency=alpha or 0,BorderSizePixel=0,Active=false,
    })
    make(piece,"UICorner",{CornerRadius=UDim.new(0,radius)})
    return piece
end
local spray=make(gui,"Frame",{
    Name="SlimeSpray",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),
    ClipsDescendants=true,Active=false,Visible=false,
})
local drips={}
local banner=blob(gui,"SlimeRain",ink,0,0,400,86,21)
banner.Visible=false
local bannerScale=make(banner,"UIScale",{Scale=1})
make(banner,"UIStroke",{Color=lime,Thickness=2,Transparency=.08})
make(banner,"UIGradient",{Color=ColorSequence.new(Color3.fromHex("FFFFFF"),Color3.fromHex("84CFFC")),Rotation=70})
local function alertText(name,str,x,y,w,h,size,color)
    return make(banner,"TextLabel",{
        Name=name,Text=str,TextColor3=color,TextSize=size,Font=Enum.Font.GothamBlack,
        Position=U(x,y),Size=U(w,h),BackgroundTransparency=1,Active=false,
    })
end
local mascot=blob(banner,"Jelly",jade,14,21,55,45,22)
local mascotScale=make(mascot,"UIScale",{Scale=1})
blob(mascot,"Tuft",lime,15,-8,25,20,10)
blob(mascot,"Dome",lime,3,0,49,38,19)
blob(mascot,"Glaze",Color3.fromHex("F8FFE6"),10,5,12,6,3)
for _,x in {15,33} do blob(mascot,"Eye",ink,x,15,7,11,4) end
blob(mascot,"Bill",Color3.fromHex("FF982B"),19,26,17,8,4)
local headline=alertText("Headline","SLIME RAIN",73,6,204,46,33,lime)
local timerBack=blob(banner,"TimePanel",lime,284,12,104,43,13)
local countdown=alertText("Remaining","",284,12,104,43,29,ink)
local hint=alertText("HatchHint","",76,49,203,20,13,jade)
local meter=blob(banner,"TimeRail",Color3.fromHex("255D59"),79,71,305,6,3)
local fill=blob(meter,"RemainingFill",jade,0,0,305,6,3)
local compact=false
local function resize()
    local v=gui.AbsoluteSize
    if v.X<24 or v.Y<24 then return end
    local touch=game:GetService("UserInputService").TouchEnabled==true
    local placement=UI.layout(v.X,v.Y,touch,238,36)
    local slime=UI.layout(v.X,v.Y,touch,238,60)
    fits=placement.visible;slimeFits=slime.visible
    scale.Scale=1
    card.AnchorPoint=Vector2.zero
    card.Position=U(placement.x,placement.y);card.Size=U(placement.w,36)
    emblem.Position=U(10,10)
    title.Position=U(34,2);title.Size=U(placement.w-42,18)
    caption.Position=U(34,20);caption.Size=U(placement.w-42,14)
    title.TextSize=if placement.w<210 then 12 else 14
    caption.TextSize=11
    compact=v.X<940 or v.Y<330
    banner.AnchorPoint=Vector2.zero;banner.Position=U(slime.x,slime.y)
    banner.Size=U(slime.w,60);bannerScale.Scale=1
    mascot.Position=U(7,8);mascotScale.Scale=.54
    local tw=if slime.w<210 then 54 else 65
    headline.Position=U(43,3);headline.Size=U(slime.w-43-tw-7,29)
    headline.TextSize=if slime.w<210 then 15 else 18
    timerBack.Position=U(slime.w-tw-5,5);timerBack.Size=U(tw,28)
    countdown.Position=timerBack.Position;countdown.Size=timerBack.Size;countdown.TextSize=19
    hint.Position=U(7,32);hint.Size=U(slime.w-14,18);hint.TextSize=if slime.w<190 then 11 else 13
    hint.Visible=true
    meter.Position=U(8,53);meter.Size=U(slime.w-16,5);meter.Visible=not compact
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()

-- Mounted only when full effects are allowed. Restrict motion to the outer
-- edges of the screen so the player's route, waves and skill targets stay clear.
local function slimeOverlay(mode,showCard,showFX,now)
    local active=mode.active and mode.event.id=="slime_rain"
    banner.Visible=active and showCard and slimeFits
    card.Visible=showCard and (not active or not slimeFits)
    spray.Visible=active and showFX
    if not active then
        if #drips>0 then
            for _,drop in ipairs(drips) do drop:Destroy() end
            table.clear(drips)
        end
        return
    end
    local digits=Presentation.clock(mode.remaining)
    if countdown.Text~=digits then
        countdown.Text=digits
        fill.Size=UDim2.fromScale(mode.remaining/mode.event.duration,1)
    end
    local message=if state:GetAttribute("VariantsWired")==true
        then string.format(if compact then "%d%% SLIME HATCH ODDS" else "%d%% SLIME HATCH CHANCE",mode.event.variantBps/100)
        else "HARBOR WEATHER"
    if hint.Text~=message then hint.Text=message end
    if not showFX then
        mascot.Rotation=0
        return
    end
    if #drips==0 then
        for i=1,12 do
            local width=12+i*7%15
            local drop=blob(spray,"Slime",if i%2==0 then jade else lime,0,0,width,width,18,.32)
            blob(drop,"Gleam",Color3.fromHex("F5FFF1"),4,5,4,7,3,.24)
            drips[i]=drop
        end
    end
    local t=now-mode.startTime
    mascot.Rotation=6*math.sin(t*2.4)
    for i,drop in ipairs(drips) do
        local right=i>6
        local x=if right then 1 else 0
        local width=12+i*7%15
        if i%3==0 then
            local phase=(t/(4+i*.2)+i*.37)%1
            drop.Position=UDim2.new(x,if right then -width-4 else 4,phase,-width)
        else
            local offset=(i-1)%6*19
            local height=(if compact then 23 else 53)+12*math.sin(t*1.7+i*2)
            drop.Size=U(width,height+14)
            drop.Position=UDim2.new(x,if right then -offset-width else offset,0,-10)
        end
    end
end

local folder=nil
local motes,meteors={},{}
local shownCycle=-1
local function clear()
    if folder then folder:Destroy(); folder=nil end
    table.clear(motes)
    table.clear(meteors)
end
local function part(name,color,size,shape,transparency)
    return make(folder,"Part",{
        Name=name,Size=size,Shape=shape,Material=Enum.Material.Neon,Color=color,
        Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false,
        Transparency=transparency,
    })
end
-- Claude alternate patch47/55: tapered meteor heads and tails close enough
-- to read against the sky. Adapted to this renderer's existing exclusive
-- pool, full-effects gate and former 16-part meteor budget.
local function buildMeteors(color,secondary)
    for i=1,4 do
        local m={pieces={},lap=-1,low=i<=3}
        for k=0,3 do
            local wide=if k==0 then 2.6 else 2.1*(1-k/4.4)
            local p=part(if k==0 then "Meteor head" else "Meteor tail",if k==0 then Color3.fromHex("FFF3D8") elseif i%3==0 then secondary else color,
                if k==0 then Vector3.new(wide,wide,wide) else Vector3.new(wide,wide,13),if k==0 then Enum.PartType.Ball else Enum.PartType.Block,1)
            m.pieces[k+1]=p
        end
        table.insert(meteors,m)
    end
end
local function build(event)
    clear()
    folder=make(workspace,"Folder",{Name="LocalHarborPhenomena"})
    local color,secondary=Color3.fromHex(event.color),Color3.fromHex(event.secondary)
    local kind=event.kind
    if kind=="meteor" then buildMeteors(color,secondary) return end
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
    local count=if kind=="rain" then 24 elseif kind=="stars" then 20 else 14
    local nearCount=if kind=="rain" then 18 elseif kind=="stars" then 12 else 8
    for i=1,count do
        local near=i<=nearCount
        local size=if kind=="rain" then Vector3.new(if near then .19 else .55,if near then 1.9 else 2.5,if near then .19 else .55)
            else Vector3.new(if near then .45 else .95,if near then .45 else .95,if near then .45 else .95)
        local mote=part(if near then "Nearby sky accent" else "Distant sky accent",if i%3==0 then secondary else color,size,
            if kind=="rain" then Enum.PartType.Block else Enum.PartType.Ball,.34)
        local a=i*2.39996
        table.insert(motes,{part=mote,angle=a,phase=i*.137,near=near,radius=if near then 10+(i%5)*3.8 else 83+(i%4)*14})
    end
end
-- Each trajectory is fixed for one lap. A portal/camera jump or a resumed
-- hidden pool forgets the old origin, then waits for a fresh non-flashing lap.
local meteorEye
local function animateMeteors(t)
    local cam=workspace.CurrentCamera
    if not cam then return end
    local look,eye=cam.CFrame.LookVector,cam.CFrame.Position
    if not meteorEye or (meteorEye-eye).Magnitude>80 then
        for _,m in ipairs(meteors) do m.lap=-1 end
        meteorEye=eye
    end
    for i,m in ipairs(meteors) do
        local every=3.6+(i%4)*.8
        local run=t/every+i*.618034
        local lap=math.floor(run)
        local p=(run-lap)*every/1.7
        if lap~=m.lap then
            m.lap=lap
            m.skip=p>.3
            local spin=math.atan2(look.Z,look.X)+(((lap*7+i)*.618034)%1-.5)*1.5
            local far=100+40*((lap*.7548+i*.5698)%1)
            local side=if (lap+i)%2==0 then 1 else -1
            m.from=Vector3.new(eye.X+math.cos(spin)*far,if m.low then 46 else 84,eye.Z+math.sin(spin)*far)
            m.way=Vector3.new(-math.sin(spin)*side*46,if m.low then -25 else -32,math.cos(spin)*side*46)
        end
        local shown=p<1 and not m.skip
        if shown then
            local at=m.from+m.way*p
            local dir=m.way.Unit
            -- Smooth fade at both ends; no screen-space blast or lighting flash.
            local fade=math.min(1,p*4,(1-p)*3)
            for k,piece in ipairs(m.pieces) do
                local middle=if k==1 then at else at-dir*(7+(k-2)*12.4)
                piece.CFrame=CFrame.lookAt(middle,middle+dir)
                piece.Transparency=1-fade*(if k==1 then .73 else .62*(1-(k-2)/3.2))
            end
        else
            for _,piece in ipairs(m.pieces) do piece.Transparency=1 end
        end
    end
end
local lastCenter
local function animate(event,t,hrp,dt)
    local kind=event.kind
    if kind=="meteor" then animateMeteors(t) return end
    local center=hrp and hrp.Position or Vector3.new(0,9,0)
    if not lastCenter or (lastCenter-center).Magnitude>45 then lastCenter=center end
    lastCenter=lastCenter:Lerp(center,1-math.exp(-math.min(dt,.1)*4))
    for _,m in ipairs(motes) do
        local a=m.angle
        local x,z=math.cos(a)*m.radius,math.sin(a)*m.radius
        local base=if m.near then lastCenter else Vector3.zero
        if kind=="rain" then
            local p=(t/2.8+m.phase)%1
            local shift=(if m.near then 2 else 5)*p
            local y=if m.near then 5+24*(1-p) else 88-52*p
            local at=base+Vector3.new(x+shift,y,z+shift*.34)
            m.part.CFrame=CFrame.new(at)*CFrame.Angles(0,0,-.08)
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
    local at=hrp.Position
    local zone=player:GetAttribute("MapZone")
    if zone=="outer" then
        -- Match Lookout's live giant-wave warning; never apply starter wave
        -- coordinates or the starter epoch to the remote harbor.
        if hasHazard and Dock:GetAttribute("HazardsWired")==true and Hazard.inRoute(at.X,at.Z) then
            local f=Hazard.forecast(now,at.X,at.Z,player:GetAttribute("JumpAppliedPower") or 58,hrp.AssemblyLinearVelocity.Z)
            return f~=nil and f.active and f.seconds<=1.8
        end
        return false
    end
    if zone=="stormglass" or zone=="embervault" or zone=="aurora" then return false end
    local epoch=Dock:GetAttribute("Epoch")
    if type(epoch)~="number" then return false end
    local lane,r,side=C.locate(at.X,at.Z)
    if r<=C.Bank or (hasHub and Hub.onHubSafe(at.X,at.Z)) then return false end
    local distance=C.wave(now-epoch,lane)
    local dir=C.Lanes[lane]
    local velocity=hrp.AssemblyLinearVelocity
    local impact=C.contact(distance,r,velocity.X*dir.x+velocity.Z*dir.z,side)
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
        player:GetAttribute("LocalPetPanelOpen")==true or player:GetAttribute("LocalUpgradeOpen")==true or player:GetAttribute("LocalFastTravelOpen")==true,player:GetAttribute("LocalRescueJournalOpen")==true,
        gui.Parent:FindFirstChild("HatchCinema")~=nil,player:GetAttribute("SecretObbyActive")==true,
        danger(now,hrp),fits,player:GetAttribute("LowFX")==true)
    local blocked=UI.blocked(player,gui,false)
    showCard=showCard and not UI.activity(gui) and not blocked
    -- Keep pooled weather detached under portal/initial loading and other
    -- contextual blockers; the canonical hazard UI remains independent.
    showFX=showFX and not blocked
    slimeOverlay(mode,showCard,showFX,now)
    if title.Text~=mode.title then title.Text=mode.title end
    if caption.Text~=mode.caption then caption.Text=mode.caption end
    local color=if mode.active then Color3.fromHex(mode.event.color) else neutral
    edge.Color=color; emblem.BackgroundColor3=color
    edge.Thickness=if mode.active then 2 else 1
    edge.Transparency=if mode.active then .12 else .45
    if not mode.active then
        if folder then clear() end
        shownCycle=-1; lastCenter=nil; meteorEye=nil
        return
    end
    if shownCycle~=mode.cycle then
        if folder then clear() end
        shownCycle=mode.cycle; lastCenter=nil; meteorEye=nil
    end
    if not showFX then
        -- Keep existing active geometry pooled while urgent/UI/LowFX takes priority,
        -- then resume without recreating it every wave. Inactivity destroys the pool.
        if folder then folder.Parent=nil end
        meteorEye=nil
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
