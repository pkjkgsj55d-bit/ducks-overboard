-- The jar, the fireflies and the team card of Firefly Glade. Local looks only; the server runs the game.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local UI=require(script.Parent:WaitForChild("ContextualHud"))
local Shared=Rep:WaitForChild("Shared")
if not Shared:FindFirstChild("MapExpansionPolicy") then return end -- this version has no Harbor Exchange
local F=require(Shared:WaitForChild("FireflyGlade"))
local Config=require(Shared:WaitForChild("Config"))
local board=Rep:WaitForChild("FireflyGlade",10)
if not board then return end
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local ball,rod=Enum.PartType.Ball,Enum.PartType.Cylinder
local smooth,neon,glass=Enum.Material.SmoothPlastic,Enum.Material.Neon,Enum.Material.Glass
local navy,cream,gold,mint=hex("162C48"),hex("FFF6DF"),hex("FFD65A"),hex("8CE8DA")
local amber=hex("FFB21F")
local pi,sin,cos=math.pi,math.sin,math.cos
local up=A(0,0,pi/2)
local floorY=Config.Floor
local folder=Instance.new("Folder")
folder.Name="FireflyGladeArt"
-- Keep the art detached until the appropriately zoned player approaches.
folder.Parent=nil
local function piece(color,size,cf,shape,material)
    local p=Instance.new("Part")
    p.Name="Glade"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Shape=shape or Enum.PartType.Block
    p.Material,p.Color,p.Size,p.CFrame=material or smooth,color,size,cf
    p.Parent=folder
    return p
end
-- The start pad: a round mossy rug with petals, and a big glass jar on a stump behind it.
local pad=V(F.Pad.x,floorY,F.Pad.z)
piece(hex("3F8F63"),V(.08,F.Pad.r*2+.8,F.Pad.r*2+.8),C(pad+V(0,.2,0))*up,rod)
local heart=piece(hex("6CC78A"),V(.08,F.Pad.r*2,F.Pad.r*2),C(pad+V(0,.24,0))*up,rod)
for i=1,6 do
    local a=i*pi/3
    piece(gold,V(.05,.9,.9),C(pad+V(2.6*cos(a),.28,2.6*sin(a)))*up,rod)
end
local jar=V(F.Jar.x,floorY,F.Jar.z)
piece(hex("8A5E3C"),V(1.3,3.2,3.2),C(jar+V(0,.65,0))*up,rod,Enum.Material.Wood)
piece(hex("D9A873"),V(.06,2.7,2.7),C(jar+V(0,1.32,0))*up,rod,Enum.Material.Wood)
local bowl=piece(hex("CFF5FF"),V(2.7,2.4,2.4),C(jar+V(0,2.7,0))*up,rod,glass)
bowl.Transparency=.65
piece(hex("B9814F"),V(.45,1.9,1.9),C(jar+V(0,4.25,0))*up,rod,Enum.Material.Wood)
local inJar={}
for i=1,4 do inJar[i]=piece(gold,V(.3,.3,.3),C(jar+V(0,2.7,0)),ball,neon) end
-- Fireflies, made once and used again. Each has a soft ring on the ground that shows where to stand.
local hidden=C(0,-80,0)
local bugs={}
for i=1,F.Most do
    bugs[i]={
        glow=piece(amber,V(1.7,1.7,1.7),hidden,ball,neon),
        halo=piece(gold,V(3,3,3),hidden,ball,neon),
        head=piece(hex("5A3B2A"),V(1.15,1.15,1.15),hidden,ball),
        eyes={piece(cream,V(.4,.46,.4),hidden,ball),piece(cream,V(.4,.46,.4),hidden,ball)},
        pupils={piece(navy,V(.22,.28,.22),hidden,ball),piece(navy,V(.22,.28,.22),hidden,ball)},
        wings={piece(cream,V(1.7,.08,.85),hidden),piece(cream,V(1.7,.08,.85),hidden)},
        ring=piece(amber,V(.05,F.Reach*2,F.Reach*2),hidden,rod,neon),
        heart=piece(cream,V(.05,F.Reach*2-.9,F.Reach*2-.9),hidden,rod),
        phase=i*1.7,
    }
    bugs[i].ring.Transparency,bugs[i].heart.Transparency,bugs[i].halo.Transparency=1,1,.7
    for _,w in ipairs(bugs[i].wings) do w.Transparency=.25 end
end
local function tuck(b)
    b.spot,b.gone=nil,nil
    for _,p in ipairs({b.glow,b.halo,b.head,b.ring,b.heart}) do p.CFrame=hidden end
    for i=1,2 do b.wings[i].CFrame,b.eyes[i].CFrame,b.pupils[i].CFrame=hidden,hidden,hidden end
    b.ring.Transparency,b.heart.Transparency=1,1
end
local function text(parent,y,height,size,font,color)
    local l=Instance.new("TextLabel")
    l.BackgroundTransparency=1
    l.Position,l.Size=UDim2.new(0,8,0,y),UDim2.new(1,-16,0,height)
    l.TextSize,l.Font,l.TextColor3,l.TextWrapped=size,font,color,true
    UI.label(l,size>=18)
    l.Text=""
    l.Parent=parent
    return l
end
local function card(parent)
    local f=Instance.new("Frame")
    f.Size,f.BackgroundColor3,f.BackgroundTransparency=UDim2.fromScale(1,1),navy,.12
    f.BorderSizePixel=0
    f.Parent=parent
    local corner=Instance.new("UICorner")
    corner.CornerRadius=UDim.new(0,12)
    corner.Parent=f
    UI.card(f,"92E94A")
    return f
end
local sign=Instance.new("BillboardGui")
sign.Size,sign.StudsOffset,sign.MaxDistance=UDim2.fromOffset(240,58),V(0,7.4,0),70
sign.Parent=heart
local signCard=card(sign)
local title=text(signCard,5,24,18,Enum.Font.GothamBold,cream)
local detail=text(signCard,29,24,14,Enum.Font.GothamMedium,hex("CFE6F5"))
-- Team card, in the same calm corner as the race timer. The two games are on different islands.
local gui=Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.DisplayOrder="FireflyGlade",false,2
gui.Enabled=false
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
gui.Parent=player:WaitForChild("PlayerGui")
local holder=Instance.new("Frame")
holder.AnchorPoint=Vector2.new(0,.5)
holder.Position,holder.Size=UDim2.new(0,12,.5,0),UDim2.fromOffset(182,68)
holder.BackgroundTransparency=1
holder.Parent=gui
local fits=true
local function resize() fits=UI.place(gui,holder,238,68).visible end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local teamCard=card(holder)
local top=text(teamCard,5,24,18,Enum.Font.GothamBold,cream)
local under=text(teamCard,30,18,14,Enum.Font.GothamMedium,mint)
local rail=Instance.new("Frame")
rail.Position,rail.Size=UDim2.new(0,12,1,-13),UDim2.new(1,-24,0,5)
rail.BackgroundColor3,rail.BorderSizePixel=hex("35506F"),0
rail.Parent=teamCard
local fill=Instance.new("Frame")
fill.Size,fill.BackgroundColor3,fill.BorderSizePixel=UDim2.fromScale(0,1),gold,0
fill.Parent=rail
local chime=Instance.new("Sound")
chime.SoundId="rbxasset://sounds/electronicpingshort.wav"
chime.Volume=.3
chime.Parent=gui
local function ring(pitch)
    if player:GetAttribute("SoundOff")==true then return end
    chime.PlaybackSpeed=pitch
    chime:Play()
end
local function get(n) return board:GetAttribute(n) or 0 end
local wrote={}
local function write(label,value)
    if wrote[label]~=value then
        wrote[label]=value
        label.Text=value
    end
end
local function flies(n) return if n==1 then "1 firefly" else n.." fireflies" end
-- Match the fireflies on screen to the server's list. A caught one floats up and away.
local function match(clock)
    local list=F.unpack(board:GetAttribute("Flies") or "")
    for _,b in ipairs(bugs) do
        if b.spot and not b.gone then
            if list[b.spot] then list[b.spot]=nil else b.gone=clock b.ring.Transparency,b.heart.Transparency=1,1 end
        end
    end
    for spot in pairs(list) do
        local use
        for _,b in ipairs(bugs) do if not b.spot then use=b break end end
        if not use then for _,b in ipairs(bugs) do if b.gone then use=b break end end end
        if use then
            tuck(use)
            use.spot,use.born=spot,clock
            use.ring.CFrame=C(F.Spots[spot].x,floorY+.22,F.Spots[spot].z)*up
            use.heart.CFrame=use.ring.CFrame+V(0,.03,0)
            use.ring.Transparency,use.heart.Transparency=.1,.55
        end
    end
end
local shown=false
local listening=board:GetAttributeChangedSignal("Flies"):Connect(function() if shown then match(os.clock()) end end)
local wasIn,level,count,overUntil=false,0,0,0
local function heard()
    local now=player:GetAttribute("GladeIn")==true
    local t=workspace:GetServerTimeNow()
    if now and not wasIn then ring(1.2) level,count=1,0 end
    if wasIn and not now then
        overUntil=t+5
        ring(.8)
    end
    if now and get("Level")>level then level=get("Level") ring(1.9)
    elseif now and (player:GetAttribute("GladeCount") or 0)>count then ring(1+.07*(get("Caught")%10)) end
    count=player:GetAttribute("GladeCount") or 0
    wasIn=now
end
local nextWords=0
local drawing=Run.RenderStepped:Connect(function()
    local clock=os.clock()
    local t=workspace:GetServerTimeNow()
    if t>=nextWords then
        nextWords=t+.1
        heard()
        local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        local near=player:GetAttribute("MapZone")=="outer" and root~=nil and (root.Position.X-F.Center.x)^2+(root.Position.Z-F.Center.z)^2<190^2
        if near~=shown then
            shown=near
            if near then match(clock) end
            folder.Parent=if near then workspace else nil
        end
        local playing=get("Level")
        local go,best=get("Go"),get("Best")
        if playing>0 then
            write(title,"Level "..playing.." is on!")
            write(detail,"Next game in a moment")
        elseif go>0 then
            local waiting=get("Waiting")
            write(title,"Starts in "..math.max(0,math.ceil(go-t)))
            write(detail,if waiting==1 then "Friends can hop on!" else waiting.." friends ready")
        else
            write(title,"Firefly Glade")
            write(detail,if best>0 then "Best: level "..best.." by "..board:GetAttribute("BestName") else "Stand here to catch fireflies")
        end
        local busy=UI.blocked(player,gui,false) or not fits
        local over=not wasIn and t<overUntil
        gui.Enabled=shown and (wasIn or over) and not busy
        rail.Visible=wasIn
        if wasIn then
            local left=math.clamp(get("Ends")-t,0,F.Time)
            write(top,"Level "..playing.."   "..math.ceil(left).."s")
            write(under,get("Caught").." of "..flies(get("Need")))
            fill.Size=UDim2.fromScale(left/F.Time,1)
        elseif over then
            local done=player:GetAttribute("GladeLevel") or 0
            write(top,if done>0 then "Finished level "..done.."!" else "So close!")
            write(under,"You caught "..flies(player:GetAttribute("GladeCount") or 0))
        end
    end
    if not shown then return end
    local low=player:GetAttribute("LowFX")==true
    local s=if low then 0 else clock
    for i,p in ipairs(inJar) do
        p.CFrame=C(jar+V(.65*sin(s*.9+i*1.6),2.6+.7*sin(s*.7+i*2.3),.65*cos(s*.8+i*2.1)))
    end
    for _,b in ipairs(bugs) do
        if b.spot then
            local rise=if b.gone then (clock-b.gone)/.6 else 0
            if rise>=1 then tuck(b) else
                local q=F.Spots[b.spot]
                local grow=math.clamp((clock-b.born)*4,.2,1)
                local e=s+b.phase
                local at=V(q.x+.7*sin(e*1.3),floorY+3.2*grow+.45*sin(e*2.1)+rise*rise*12,q.z+.7*cos(e*1.1))
                local frame=C(at)*A(0,e*.6+rise*9,0)
                local flap=if low then .3 else .3+.6*sin(clock*22+b.phase)
                b.glow.CFrame=frame*C(0,0,.75)
                b.halo.CFrame=b.glow.CFrame
                b.head.CFrame=frame*C(0,.1,-.4)
                -- Eyes blink now and then, each firefly in its own time.
                local shut=not low and (clock+b.phase)%3.4<.13
                for i,side in ipairs({-1,1}) do
                    b.eyes[i].CFrame=frame*C(side*.27,.3,-.86)
                    b.pupils[i].CFrame=if shut then hidden else frame*C(side*.27,.3,-1.0)
                    b.wings[i].CFrame=frame*C(side*.15,.7,.1)*A(0,0,side*flap)*C(side*.85,0,0)
                end
                if shut~=b.shut then
                    b.shut=shut
                    for _,e in ipairs(b.eyes) do e.Size=if shut then V(.4,.08,.4) else V(.4,.46,.4) end
                end
            end
        end
    end
end)
script.Destroying:Connect(function()
    listening:Disconnect()
    drawing:Disconnect()
    folder:Destroy()
    gui:Destroy()
end)
