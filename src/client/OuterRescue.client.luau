-- Local expanded-zone ducks and bank rings. Client cannot capture or award.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local C=require(Rep.Shared.Config)
local O=require(Rep.Shared.OuterRescueRoute)
local S=require(Rep.Shared.StormglassRescueRoute)
local M=require(Rep.Shared.MapExpansionPolicy)
local player=Players.LocalPlayer
local folder=nil
local shown=nil
local ducks={}
-- Ducks that go out of range wait here and are used again, so walking never rebuilds them.
local spare={}
local function park(m,key)
    m.Parent=nil
    m:SetAttribute("RescueVisualSite",nil)
    spare[key]=spare[key] or {}
    if #spare[key]<6 then table.insert(spare[key],m) else m:Destroy() end
end
local beacons={}
local beaconColors={Color3.fromHex("88EFFF"),Color3.fromHex("5EF1BF"),Color3.fromHex("FFD58A")}
local beaconDark=Color3.fromHex("637294")
local lastMarks,lastLow,lastDuckLow=nil,nil,nil
local function cleanup()
    for _,m in pairs(ducks) do m:Destroy() end
    for _,list in pairs(spare) do for _,m in ipairs(list) do m:Destroy() end end
    table.clear(spare)
    if folder then folder:Destroy(); folder=nil end
    table.clear(ducks)
    table.clear(beacons)
    lastMarks,lastLow,lastDuckLow=nil,nil,nil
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
local function model(spot,storm)
    local bird=C.Birds[spot.kind]
    local color=Color3.fromHex(bird.color)
    local wing=color:Lerp(Color3.fromHex("FFFDF2"),.32)
    local navy=Color3.fromHex("162C48")
    local m=Instance.new("Model");m.Name=bird.name..(if storm then " - Stormglass rescue" else " - outer rescue")
    m.WorldPivot=CFrame.identity
    local function piece(n,c,s,x,y,z)
        local p=shape(m,n,c,Vector3.new(s[1],s[2],s[3]),Vector3.new(x,y,z))
        local mesh=Instance.new("SpecialMesh");mesh.MeshType=Enum.MeshType.Sphere;mesh.Parent=p
    end
    piece("Body",color,{1.85,1.46,2.18},0,.83,.16)
    piece("Head",color,{1.6,1.55,1.56},0,1.74,-.49)
    piece("Bill",Color3.fromHex("FF882E"),{1.01,.33,.78},0,1.55,-1.19)
    piece("Tail",wing,{.67,.45,.96},0,1.12,1.04)
    for _,s in ipairs({-1,1}) do
        piece("Eye",navy,{.23,.28,.23},s*.432,1.9,-1.105)
        piece("Wing",wing,{.42,.85,1.4},s*.82,.92,.34)
    end
    if storm then
        -- Distinct original sapphire crest, no gameplay variant or reward claim.
        local gem=shape(m,"Stormglass crest",Color3.fromHex("87E6FF"),Vector3.new(.44,.54,.44),Vector3.new(0,2.48,-.44))
        gem.CFrame*=CFrame.Angles(0,math.pi/4,math.pi/4)
        gem.Material=Enum.Material.Glass
    end
    m:PivotTo(CFrame.new(spot.x,6.12,spot.z))
    return m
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
    -- The first LowFX tick must settle already-visible ducks to the exact
    -- static floor. Subsequent LowFX ticks do no pivot writes.
    local settle=low and lastDuckLow~=true
    lastDuckLow=low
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
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local selected,ids={},{}
    if root then
        ids=C.nearest(route.Spots,root.Position.X,root.Position.Z,if low then 65 else 110,
            if low then 14 else 36,function(i) return bits:sub(i,i)=="0" end)
        for _,i in ipairs(ids) do selected[i]=true end
    end
    for i,m in pairs(ducks) do
        if not selected[i] then park(m,route.Spots[i].kind);ducks[i]=nil end
    end
    -- Nearest first. A fresh arrival shows the closest ones at once and the rest within a second.
    local built,most=0,if next(ducks) then 6 else 14
    for _,i in ipairs(ids) do
        local s=route.Spots[i]
        local m=ducks[i]
        local fresh=not m
        if not m then
            m=spare[s.kind] and table.remove(spare[s.kind])
            if not m then
                -- A few at a time, so arriving on an island never freezes the picture.
                if built>=most then continue end
                built+=1
                m=model(s,current=="stormglass")
            end
            ducks[i]=m
            m:SetAttribute("RescueVisualSite",i)
        end
        if fresh or not low or settle then
            m:PivotTo(CFrame.new(s.x,6.12+(if low then 0 else .1+.09*math.sin(t*5+i)),s.z)*CFrame.Angles(0,i*math.pi/2,0))
        end
        -- Never show a repurposed model at its old site's transform.
        if fresh then m.Parent=folder end
    end
end)
script.Destroying:Connect(function() connection:Disconnect();cleanup() end)
