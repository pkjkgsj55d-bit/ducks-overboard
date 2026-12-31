-- The harbor lighthouse starts neglected and is repaired by this player's rescued ducks.
-- Local looks only. The server owns the rescued total, and collisions never change.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local Mission=require(Rep:WaitForChild("Shared"):WaitForChild("Mission"))
-- This script reads the map once, so wait until all of it has arrived. On slow connections it comes in after we start.
if not game:IsLoaded() then game.Loaded:Wait() end
local tower=workspace:WaitForChild("Harbor"):WaitForChild("Lighthouse")
local hex=Color3.fromHex
local grime,dark,warm=hex("6E6A5E"),hex("39434B"),hex("FFD27A")
-- Which finished repair restores each named part.
local groups={
    Lantern=1,
    Foundation=2,Stripe=2,Wall=2,
    Window=3,PortRim=3,
    Walk=4,Rim=4,Roof=4,Cap=4,Finial=4,Pennant=4,PennantTip=4,
}
local parts={}
for _,p in tower:GetDescendants() do
    if p:IsA("BasePart") then
        local name=string.match(p.Name,"^%a+")
        if groups[name] then table.insert(parts,{part=p,name=name,need=groups[name],color=p.Color,material=p.Material}) end
    end
end
local function look(item,stage)
    local done=stage>=item.need
    if item.name=="Lantern" then
        if not done then return dark,Enum.Material.Glass,0 end
        return if stage>=5 then item.color else hex("C98B35"),Enum.Material.Neon,0
    elseif item.name=="Window" then
        if done then return warm,Enum.Material.Neon,0 end
        return dark,item.material,0
    elseif item.name=="Pennant" or item.name=="PennantTip" then
        return item.color,item.material,if done then 0 else 1
    end
    return if done then item.color else item.color:Lerp(grime,.62),item.material,0
end
local folder=Instance.new("Folder")
folder.Name="LocalBeacon"
folder.Parent=workspace
local function glow(size,cf,shape,alpha)
    local p=Instance.new("Part")
    p.Name="Light"
    p.Anchored=true
    p.CanCollide=false
    p.CanTouch=false
    p.CanQuery=false
    p.CastShadow=false
    p.Material=Enum.Material.Neon
    p.Color=warm
    p.Shape=shape
    p.Size=size
    p.CFrame=cf
    p.Transparency=alpha
    p.Parent=folder
    return p
end
-- The tower fades while a player stands under it, so a repair also sends a ring of light over the deck.
local function celebrate()
    if player:GetAttribute("LowFX") then return end
    local flat=CFrame.new(0,6.2,0)*CFrame.Angles(0,0,math.pi/2)
    local ring=glow(Vector3.new(.05,4,4),flat,Enum.PartType.Cylinder,.25)
    Tween:Create(ring,TweenInfo.new(1.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(.05,46,46),Transparency=1}):Play()
    Debris:AddItem(ring,1.4)
end
local beams={}
local spin
local function sweep()
    if #beams==0 then
        for i=1,2 do beams[i]=glow(Vector3.new(74,2.6,2.6),CFrame.new(0,43,0),Enum.PartType.Block,.82) end
    end
    if spin then return end
    spin=Run.RenderStepped:Connect(function()
        -- Shared clock, so everyone who finished the light sees it point the same way. Light effects holds it still.
        local a=if player:GetAttribute("LowFX") then .6 else workspace:GetServerTimeNow()*.45%(2*math.pi)
        for i,p in ipairs(beams) do
            p.CFrame=CFrame.new(0,43,0)*CFrame.Angles(0,a+(i-1)*math.pi,0)*CFrame.new(41,0,0)
        end
    end)
end
local shown=-1
local function refresh()
    local stage=Mission.stage(player:GetAttribute("Saved") or 0)
    if stage==shown then return end
    local animate=shown>=0 and not player:GetAttribute("LowFX")
    for _,item in ipairs(parts) do
        local color,material,alpha=look(item,stage)
        item.part.Material=material
        if animate then
            Tween:Create(item.part,TweenInfo.new(1.4),{Color=color,Transparency=alpha}):Play()
        else
            item.part.Color,item.part.Transparency=color,alpha
        end
    end
    if shown>=0 and stage>shown then celebrate() end
    if stage>=#Mission.Stages then sweep() end
    shown=stage
end
refresh()
player:GetAttributeChangedSignal("Saved"):Connect(refresh)
