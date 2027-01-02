-- Local expanded-zone ducks and bank rings. Client cannot capture or award.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local C=require(Rep.Shared.Config)
local O=require(Rep.Shared.OuterRescueRoute)
local S=require(Rep.Shared.StormglassRescueRoute)
local M=require(Rep.Shared.MapExpansionPolicy)
local Duck=require(script.Parent:WaitForChild("ExpeditionDuck"))
local player=Players.LocalPlayer
local net=Rep:WaitForChild("Dock")
local folder=nil
local shown=nil
local ducks={}
-- Ducks that go out of range wait here and are used again, so walking never rebuilds them.
local spare={}
local function park(m,key)
    m.model.Parent=nil
    m.model:SetAttribute("RescueVisualSite",nil)
    -- One timed Golden site: never retain old Golden models in the species pool.
    if m.gold then m.model:Destroy();return end
    spare[key]=spare[key] or {}
    if #spare[key]<6 then table.insert(spare[key],m) else m.model:Destroy() end
end
local beacons={}
local beaconColors={Color3.fromHex("88EFFF"),Color3.fromHex("5EF1BF"),Color3.fromHex("FFD58A")}
local beaconDark=Color3.fromHex("637294")
local lastMarks,lastLow=nil,nil
local function cleanup()
    for _,m in pairs(ducks) do m.model:Destroy() end
    for _,list in pairs(spare) do for _,m in ipairs(list) do m.model:Destroy() end end
    table.clear(spare)
    if folder then folder:Destroy(); folder=nil end
    table.clear(ducks)
    table.clear(beacons)
    lastMarks,lastLow=nil,nil
    shown=nil
end
local function shape(group,name,color,size,at,kind)
    local p=Instance.new("Part")
    p.Name=name; p.Size=size; p.Color=color
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    p.Material=Enum.Material.SmoothPlastic; p.Shape=kind or Enum.PartType.Block
    p.CFrame=CFrame.new(at); p.Parent=group
    return p
end
local function build(current,route)
    shown=current
    local storm=current=="stormglass"
    local zone=M.Zones[current]
    folder=Instance.new("Folder");folder.Name=if storm then "LocalStormglassRescue" else "LocalOuterRescue";folder.Parent=workspace
    -- Waiting models are created only from nearby spatial candidates.
    -- Ring radius matches authoritative bank region exactly; no collision.
    local ringColor=Color3.fromHex(if storm then "A78BFA" else "EF9178")
    for i=1,24 do
        local a=(i-.5)*math.pi/12
        local part=shape(folder,"Bank ring",ringColor,Vector3.new(4.3,.08,.62),Vector3.new(zone.x+route.Bank*math.cos(a),6.16,zone.z+route.Bank*math.sin(a)))
        part.CFrame*=CFrame.Angles(0,-a+math.pi/2,0)
    end
    local post=shape(folder,"Bank sign anchor",ringColor,Vector3.new(1,1,1),Vector3.new(zone.x,11,zone.z));post.Transparency=1
    local billboard=Instance.new("BillboardGui")
    billboard.Name=if storm then "Stormglass Bank" else "Outer Bank";billboard.Size=UDim2.fromOffset(170,42);billboard.MaxDistance=110
    billboard.AlwaysOnTop=false;billboard.Parent=post
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1);label.TextScaled=true;label.Text=if storm then "CITADEL BANK" else "BANK FLOCK HERE"
    label.Font=Enum.Font.FredokaOne;label.TextStrokeColor3=Color3.fromHex("291B24");label.TextStrokeTransparency=.12;label.TextColor3=Color3.fromHex("FFF8E4");label.BackgroundColor3=Color3.fromHex(if storm then "32365E" else "16374A")
    label.BackgroundTransparency=.15;label.Parent=billboard
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=label
    local rim=Instance.new("UIStroke");rim.Name="HarborLabelRim";rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;rim.Color=ringColor;rim.Thickness=2;rim.Parent=label
    if storm then
        -- Three static, non-interfering local indicators north/east/west of bank.
        -- No expensive lighting/particles; no attachment to movement or reward.
        for i,routeDef in ipairs(zone.routes) do
            local anchor=Vector3.new(zone.x+routeDef.dx*22,6,zone.z+routeDef.dz*22)
            shape(folder,"Beacon pedestal "..i,Color3.fromHex("394175"),Vector3.new(3,1.2,3),anchor+Vector3.new(0,.6,0))
            local gem=shape(folder,"Beacon signal "..i,Color3.fromHex("637294"),Vector3.new(2,2,2),anchor+Vector3.new(0,2.4,0))
            gem.CFrame*=CFrame.Angles(0,math.pi/4,math.pi/4)
            beacons[i]=gem
        end
    end
end
local last=0
local connection=Run.Heartbeat:Connect(function()
    local current=player:GetAttribute("MapZone")
    local route=if current=="outer" then O elseif current=="stormglass" then S else nil
    if not route then if folder then cleanup() end return end
    if current~=shown then cleanup();build(current,route) end
    local t=workspace:GetServerTimeNow()
    if t-last<.12 then return end
    last=t
    local bits=player:GetAttribute(if current=="stormglass" then "StormTaken" else "OuterTaken") or ""
    local low=player:GetAttribute("LowFX")==true
    if current=="stormglass" then
        local mark=player:GetAttribute("StormBeacons") or ""
        if mark~=lastMarks or low~=lastLow then
            for i,gem in ipairs(beacons) do
                local lit=S.beaconRoute(mark,i)
                gem.Color=if lit then beaconColors[i] else beaconDark
                gem.Material=if lit and not low then Enum.Material.Neon else Enum.Material.SmoothPlastic
            end
            lastMarks,lastLow=mark,low
        end
    end
    local goldSite
    local epoch=net:GetAttribute("Epoch")
    if current=="outer" and epoch and player:GetAttribute("FirstRescueZone")=="outer" then
        local id,_,number=O.golden(t-epoch)
        if id and (player:GetAttribute("GoldDone") or 0)~=number then goldSite=id-O.StartId end
    end
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local selected,ids={},{}
    if root then
        ids=C.nearest(route.Spots,root.Position.X,root.Position.Z,if low then 65 else 110,
            if low then 14 else 36,function(i) local b=bits:sub(i,i);return b=="0" or (i==goldSite and b=="1") end)
        for _,i in ipairs(ids) do selected[i]=true end
    end
    for i,m in pairs(ducks) do
        if not selected[i] or m.gold~=(i==goldSite) then park(m,m.poolKey);ducks[i]=nil end
    end
    -- Nearest first. A fresh arrival shows the closest ones at once and the rest within a second.
    local built,most=0,if next(ducks) then 6 else 10
    for rank,i in ipairs(ids) do
        local s=route.Spots[i]
        local m=ducks[i]
        local fresh=not m
        local isGold=i==goldSite
        local key=if isGold then "gold:"..s.kind else s.kind
        if not m then
            m=spare[key] and table.remove(spare[key])
            if not m then
                -- A few at a time, so arriving on an island never freezes the picture.
                if built>=most then continue end
                built+=1
                local bird=C.Birds[s.kind]
                if isGold then bird=table.clone(bird);bird.name="Golden "..bird.name;bird.color="FFC21A" end
                m=Duck.new(bird,current)
                m.gold=isGold;m.poolKey=key
                m.model:SetAttribute("GoldenRescue",isGold)
                if isGold then
                    local anchor=m.model:FindFirstChild("Head")
                    local sign=Instance.new("BillboardGui");sign.Size=UDim2.fromOffset(125,26);sign.StudsOffset=Vector3.new(0,2.4,0)
                    sign.AlwaysOnTop=false;sign.MaxDistance=95;sign.Parent=anchor
                    local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.Text="GOLDEN DUCK";label.TextScaled=true
                    label.TextColor3=Color3.fromHex("FFD847");label.TextStrokeColor3=Color3.fromHex("173754");label.TextStrokeTransparency=0
                    label.BackgroundTransparency=1;label.Font=Enum.Font.GothamBlack;label.Parent=sign
                end
            end
            ducks[i]=m
            m:assign(s,i,(s.cell and M.outerCell(s.x,s.z)) or M.Zones[current])
        end
        m:place(t,if not low and rank<=8 then root.Position else nil)
        if fresh then m.model.Parent=folder end
    end
end)
script.Destroying:Connect(function() connection:Disconnect();cleanup() end)
