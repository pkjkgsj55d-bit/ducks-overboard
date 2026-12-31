-- Local Outer Harbor ducks and bank ring. The client cannot capture or award.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local C=require(Rep.Shared.Config)
local O=require(Rep.Shared.OuterRescueRoute)
local player=Players.LocalPlayer
local folder=nil
local ducks={}
local function cleanup()
    for _,m in ipairs(ducks) do m:Destroy() end
    if folder then folder:Destroy(); folder=nil end
    table.clear(ducks)
end
local function shape(group,name,color,size,at,kind)
    local p=Instance.new("Part")
    p.Name=name; p.Size=size; p.Color=color
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.CastShadow=false
    p.Material=Enum.Material.SmoothPlastic; p.Shape=kind or Enum.PartType.Block
    p.CFrame=CFrame.new(at); p.Parent=group
    return p
end
local function model(spot)
    local bird=C.Birds[spot.kind]
    local color=Color3.fromHex(bird.color)
    local wing=color:Lerp(Color3.fromHex("FFFDF2"),.32)
    local navy=Color3.fromHex("162C48")
    local m=Instance.new("Model");m.Name=bird.name.." - outer rescue"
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
    m:PivotTo(CFrame.new(spot.x,6.12,spot.z))
    return m
end
local function build()
    folder=Instance.new("Folder");folder.Name="LocalOuterRescue";folder.Parent=workspace
    for i,s in ipairs(O.Spots) do ducks[i]=model(s) end
    -- Ring radius matches authoritative bank region exactly; no collision.
    local ringColor=Color3.fromHex("EF9178")
    for i=1,24 do
        local a=(i-.5)*math.pi/12
        local part=shape(folder,"Bank ring",ringColor,Vector3.new(4.3,.08,.62),Vector3.new(18*math.cos(a),6.16,1200+18*math.sin(a)))
        part.CFrame*=CFrame.Angles(0,-a+math.pi/2,0)
    end
    local post=shape(folder,"Bank sign anchor",ringColor,Vector3.new(1,1,1),Vector3.new(0,11,1200));post.Transparency=1
    local billboard=Instance.new("BillboardGui")
    billboard.Name="Outer Bank";billboard.Size=UDim2.fromOffset(170,42);billboard.MaxDistance=110
    billboard.AlwaysOnTop=false;billboard.Parent=post
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1);label.TextScaled=true;label.Text="BANK FLOCK HERE"
    label.Font=Enum.Font.GothamBold;label.TextColor3=Color3.fromHex("FFF8E4");label.BackgroundColor3=Color3.fromHex("16374A")
    label.BackgroundTransparency=.15;label.Parent=billboard
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=label
end
local last=0
local connection=Run.Heartbeat:Connect(function()
    local active=player:GetAttribute("MapZone")=="outer"
    if not active then if folder then cleanup() end return end
    if not folder then build() end
    local t=workspace:GetServerTimeNow()
    if t-last<.12 then return end
    last=t
    local bits=player:GetAttribute("OuterTaken") or ""
    local low=player:GetAttribute("LowFX")==true
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    for i,s in ipairs(O.Spots) do
        local m=ducks[i]
        local state=bits:sub(i,i)
        local visible=state=="0" and root and (root.Position-Vector3.new(s.x,6,s.z)).Magnitude<110
        if visible then
            if not m.Parent then m.Parent=folder end
            m:PivotTo(CFrame.new(s.x,6.12+(if low then 0 else .1+.09*math.sin(t*5+i)),s.z)*CFrame.Angles(0,i*math.pi/2,0))
        elseif m.Parent then m.Parent=nil end
    end
end)
script.Destroying:Connect(function() connection:Disconnect();cleanup() end)
