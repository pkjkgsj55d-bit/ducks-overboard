-- Pier Dash's start pad, pier flags and race timer. Local looks only; the server runs the race.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local UI=require(script.Parent:WaitForChild("ContextualHud"))
local P=require(Rep:WaitForChild("Shared"):WaitForChild("PierDash"))
local Config=require(Rep:WaitForChild("Shared"):WaitForChild("Config"))
local board=Rep:WaitForChild("PierDash")
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local hex=Color3.fromHex
local rod=Enum.PartType.Cylinder
local smooth,wood,neon=Enum.Material.SmoothPlastic,Enum.Material.Wood,Enum.Material.Neon
local navy,cream,gold,mint=hex("162C48"),hex("FFF6DF"),hex("FFC94A"),hex("8CE8DA")
local floorY=Config.Floor
local folder=Instance.new("Folder")
folder.Name="PierDashArt"
folder.Parent=workspace
local function piece(color,size,cf,shape,material)
    local p=Instance.new("Part")
    p.Name="Dash"
    p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
    p.Shape=shape or Enum.PartType.Block
    p.Material,p.Color,p.Size,p.CFrame=material or smooth,color,size,cf
    p.Parent=folder
    return p
end
-- Start pad: a checkered finish circle.
local pad=V(P.Pad.x,floorY,P.Pad.z)
piece(navy,V(.08,P.Pad.r*2+.5,P.Pad.r*2+.5),C(pad+V(0,.12,0))*A(0,0,math.pi/2),rod)
local heart=piece(cream,V(.08,P.Pad.r*2,P.Pad.r*2),C(pad+V(0,.15,0))*A(0,0,math.pi/2),rod)
for x=-1,1 do for z=-1,1 do
    if (x+z)%2==0 then piece(navy,V(1.15,.04,1.15),C(pad+V(x*1.15,.2,z*1.15))) end
end end
-- One flag pair beside each pier. The next one lights up while you race.
local flags={}
for i,g in ipairs(P.Gates) do
    local out=V(g.x,0,g.z).Unit
    local side=V(-out.Z,0,out.X)
    local color=hex(Config.Lanes[i].color)
    local set={cloth={},color=color}
    for _,s in ipairs({-1,1}) do
        local foot=V(g.x,floorY,g.z)+side*(s*7.6)
        piece(hex("7A5236"),V(5.2,.24,.24),C(foot+V(0,2.6,0))*A(0,0,math.pi/2),rod,wood)
        piece(gold,V(.42,.42,.42),C(foot+V(0,5.3,0)),Enum.PartType.Ball)
        local rest=CFrame.lookAt(foot+V(0,4.35,0)-side*(s*.95),foot+V(0,4.35,0)-side*(s*.95)+out)
        table.insert(set.cloth,{part=piece(color,V(1.7,1.15,.08),rest),rest=rest,hinge=s})
    end
    flags[i]=set
end
-- A soft column of light over the next flag, seen from across the harbor.
local beacon=piece(gold,V(60,1.6,1.6),C(0,-50,0),rod,neon)
beacon.Transparency=1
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
    UI.card(f,"FFD847")
    return f
end
local sign=Instance.new("BillboardGui")
sign.Size,sign.StudsOffset,sign.MaxDistance=UDim2.fromOffset(230,58),V(0,5.2,0),46
sign.Parent=heart
local signCard=card(sign)
local title=text(signCard,5,24,18,Enum.Font.GothamBold,cream)
local detail=text(signCard,29,24,14,Enum.Font.GothamMedium,hex("CFE6F5"))
-- Race card at the left edge: below chat, above the thumbstick, and away from the pet skill and jump buttons.
local gui=Instance.new("ScreenGui")
gui.Name,gui.ResetOnSpawn,gui.DisplayOrder="PierDash",false,2
gui.Enabled=false
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
gui.Parent=player:WaitForChild("PlayerGui")
local holder=Instance.new("Frame")
holder.AnchorPoint=Vector2.new(0,.5)
holder.Position,holder.Size=UDim2.new(0,12,.5,0),UDim2.fromOffset(182,58)
holder.BackgroundTransparency=1
holder.Parent=gui
local fits=true
local function resize() fits=UI.place(gui,holder,238,58).visible end
local resizing=gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local raceCard=card(holder)
local timer=text(raceCard,5,26,22,Enum.Font.GothamBold,cream)
local goal=text(raceCard,32,20,14,Enum.Font.GothamMedium,mint)
local chime=Instance.new("Sound")
chime.SoundId="rbxasset://sounds/electronicpingshort.wav"
chime.Volume=.35
chime.Parent=gui
local function ring(pitch)
    if player:GetAttribute("SoundOff")==true then return end
    chime.PlaybackSpeed=pitch
    chime:Play()
end
local function leg() return player:GetAttribute("DashLeg") or 0 end
local shownLeg,overUntil=0,0
local function changed()
    local now=leg()
    if now>shownLeg then ring(if now==1 then 1.2 else .8+now*.12) end
    if now==0 and shownLeg>0 then
        if (player:GetAttribute("DashPlace") or 0)>0 then
            overUntil=workspace:GetServerTimeNow()+5
            ring(1.6)
        else overUntil=0 end
    end
    shownLeg=now
end
local tracking=player:GetAttributeChangedSignal("DashLeg"):Connect(changed)
changed()
local places={"1st","2nd","3rd"}
local wrote={}
local function write(label,value)
    if wrote[label]~=value then
        wrote[label]=value
        label.Text=value
    end
end
local nextWords=0
local function signWords(t)
    local go=board:GetAttribute("Go") or 0
    local count=board:GetAttribute("Waiting") or 0
    local record=board:GetAttribute("Record") or 0
    if go>0 then
        write(title,"Race starts in "..math.max(0,math.ceil(go-t)))
        write(detail,if count==1 then "1 racer. Friends can hop on!" else count.." racers ready")
    else
        write(title,"Pier Dash")
        write(detail,if record>0 then "Best here: "..P.clock(record).." by "..board:GetAttribute("RecordName") else "Stand here to race all four piers")
    end
end
local drawing=Run.RenderStepped:Connect(function(dt)
    local t=workspace:GetServerTimeNow()
    local clock=os.clock()
    local low=player:GetAttribute("LowFX")==true
    local now=leg()
    if t>=nextWords then
        nextWords=t+.1
        signWords(t)
        local busy=UI.blocked(player,gui,false) or not fits
        local over=now==0 and t<overUntil
        gui.Enabled=(now>0 or over) and not busy
        if now>0 then
            write(timer,P.clock(math.max(0,t-(player:GetAttribute("DashStart") or t))))
            local at=P.Gates[now]
            write(goal,if at then "Flag "..now.." of "..#P.Gates..": "..Config.Lanes[now].name.." pier" else "Back to the start pad!")
        elseif over then
            local place,size=player:GetAttribute("DashPlace") or 1,player:GetAttribute("DashSize") or 1
            local seconds=player:GetAttribute("DashTime") or 0
            write(timer,(if size>1 then (places[place] or place.."th").."  " else "").. P.clock(seconds))
            write(goal,if seconds<=(player:GetAttribute("DashBest") or 0) then "Your best time!" else "Best "..P.clock(player:GetAttribute("DashBest") or seconds))
        end
        local at=P.target(now)
        beacon.Transparency=if now>0 then .55 else 1
        if now>0 then
            beacon.Color=if P.Gates[now] then flags[now].color else gold
            beacon.CFrame=C(at.x,floorY+36,at.z)*A(0,0,math.pi/2)
        end
        for i,set in ipairs(flags) do
            local lit=i==now
            if set.lit~=lit then
                set.lit=lit
                for _,c in ipairs(set.cloth) do c.part.Material=if lit then neon else smooth end
            end
        end
    end
    if low then return end
    for i,set in ipairs(flags) do
        for _,c in ipairs(set.cloth) do
            local turn=.22*math.sin(clock*2.1+i*1.7+c.hinge)+.08*math.sin(clock*5.3+i)
            c.part.CFrame=c.rest*C(c.hinge*.85,0,0)*A(0,turn,0)*C(-c.hinge*.85,0,0)
        end
    end
end)

script.Destroying:Connect(function()
    resizing:Disconnect();tracking:Disconnect();drawing:Disconnect();gui:Destroy();folder:Destroy()
end)
