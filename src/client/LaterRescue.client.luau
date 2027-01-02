-- Later district ducks and bank ring, local only. No capture or reward.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local C=require(Rep.Shared.Config)
local Storm=require(Rep.Shared.StormglassRescueRoute)
local M=require(Rep.Shared.MapExpansionPolicy)
local Duck=require(script.Parent:WaitForChild("ExpeditionDuck"))
local player=Players.LocalPlayer
local folder,shown=nil,nil
local ducks={}
local function clear()
    for _,d in pairs(ducks) do d.model:Destroy() end
    table.clear(ducks)
    if folder then folder:Destroy();folder=nil end
    shown=nil
end
local function shape(parent,name,color,size,pos)
    local p=Instance.new("Part")
    p.Name=name;p.Size=size;p.Color=color;p.Anchored=true
    p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
    p.Material=Enum.Material.SmoothPlastic;p.CFrame=CFrame.new(pos);p.Parent=parent
    return p
end
local function build(id,route)
    shown=id
    local zone=M.Zones[id]
    local tint=Color3.fromHex(if id=="embervault" then "FFBB66" else "9CE8F8")
    folder=Instance.new("Folder");folder.Name="LocalLaterRescue";folder.Parent=workspace
    for i=1,24 do
        local a=(i-.5)*math.pi/12
        local p=shape(folder,"Bank ring",tint,Vector3.new(4.3,.08,.62),
            Vector3.new(zone.x+route.Bank*math.cos(a),6.16,zone.z+route.Bank*math.sin(a)))
        p.CFrame*=CFrame.Angles(0,-a+math.pi/2,0)
    end
    local post=shape(folder,"Bank sign anchor",tint,Vector3.new(1,1,1),Vector3.new(zone.x,12,zone.z));post.Transparency=1
    local gui=Instance.new("BillboardGui")
    gui.Name="Later District Bank";gui.Size=UDim2.fromOffset(190,48);gui.MaxDistance=120;gui.AlwaysOnTop=false;gui.Parent=post
    local label=Instance.new("TextLabel")
    label.Size=UDim2.fromScale(1,1);label.TextScaled=true;label.Text="BANK FLOCK HERE"
    label.Font=Enum.Font.FredokaOne;label.TextStrokeColor3=Color3.fromHex("291B24");label.TextStrokeTransparency=.12;label.TextColor3=tint;label.BackgroundColor3=Color3.fromHex("263348")
    label.BackgroundTransparency=.12;label.Parent=gui
    local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,12);corner.Parent=label
    local rim=Instance.new("UIStroke");rim.Name="HarborLabelRim";rim.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;rim.Color=tint;rim.Thickness=2;rim.Parent=label
end
local last=0
local conn=Run.Heartbeat:Connect(function()
    local id=player:GetAttribute("MapZone")
    local route=Storm.Extras[id]
    if not route then if folder then clear() end;return end
    if shown~=id then clear();build(id,route) end
    local t=workspace:GetServerTimeNow()
    if t-last<.12 then return end
    last=t
    local bits=player:GetAttribute(if id=="embervault" then "EmberTaken" else "AuroraTaken") or ""
    local low=player:GetAttribute("LowFX")==true
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    for i,s in ipairs(route.Spots) do
        local pos=Vector3.new(s.x,6,s.z)
        local distance=if root then (root.Position-pos).Magnitude else math.huge
        local visible=bits:sub(i,i)=="0" and distance<110
        local m=ducks[i]
        if visible then
            if not m then
                m=Duck.new(C.Birds[s.kind],id,M.Zones[id].title)
                m:assign(s,i,M.Zones[id])
                ducks[i]=m
            end
            m:place(t,if low then nil else root.Position)
            if not m.model.Parent then m.model.Parent=folder end
        elseif m then
            if distance>175 then m.model:Destroy();ducks[i]=nil else m.model.Parent=nil end
        end
    end
end)
script.Destroying:Connect(function() conn:Disconnect();clear() end)
