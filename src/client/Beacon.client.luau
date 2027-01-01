-- The harbor lighthouse starts neglected and is repaired by this player's rescued ducks.
-- Local looks only. The server owns the rescued total, and collisions never change.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Tween=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local player=Players.LocalPlayer
local Mission=require(Rep:WaitForChild("Shared"):WaitForChild("Mission"))
local hex=Color3.fromHex
local grime,dark,warm=hex("6E6A5E"),hex("39434B"),hex("FFD27A")
local groups={
    Lantern=1,
    Foundation=2,Stripe=2,Wall=2,
    Window=3,PortRim=3,
    Walk=4,Rim=4,Roof=4,Cap=4,Finial=4,Pennant=4,PennantTip=4,
}
local tower=nil
local parts={}
local added,removing
local dirty=true
local folder=nil
local beams,rings={},{}
local spin=nil
local beamLow=nil
local shown=-1
local haveSaved=false
local lastLow=nil
local stopped=false
local function main()
    local z=player:GetAttribute("MapZone")
    return z==nil or z=="" or z=="starter" or z=="outer"
end
local function look(item,stage)
    local done=stage>=item.need
    if item.name=="Lantern" then
        if not done then return dark,Enum.Material.Glass,item.alpha end
        return if stage>=5 then item.color else hex("C98B35"),Enum.Material.Neon,item.alpha
    elseif item.name=="Window" then
        if done then return warm,Enum.Material.Neon,item.alpha end
        return dark,item.material,item.alpha
    elseif item.name=="Pennant" or item.name=="PennantTip" then
        return item.color,item.material,if done then item.alpha else 1
    end
    return if done then item.color else item.color:Lerp(grime,.62),item.material,item.alpha
end
local function cancel(tween)
    if tween then pcall(function() tween:Cancel() end) end
end
local function restore(item)
    cancel(item.tween)
    item.tween=nil
    -- Detached streamed objects may come back as the same wrapper.
    pcall(function()
        item.part.Color,item.part.Material,item.part.Transparency=item.color,item.material,item.alpha
    end)
end
local function apply(item,stage,animate)
    cancel(item.tween)
    item.tween=nil
    local color,material,alpha=look(item,stage)
    item.part.Material=material
    if animate then
        item.tween=Tween:Create(item.part,TweenInfo.new(1.4),{Color=color,Transparency=alpha})
        item.tween:Play()
    else
        item.part.Color,item.part.Transparency=color,alpha
    end
end
local function ensureFolder()
    if not folder then
        folder=Instance.new("Folder")
        folder.Name="LocalBeacon"
        folder.Parent=workspace
    end
end
local function glow(size,cf,shape,alpha)
    ensureFolder()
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
local function stopSpin()
    if spin then spin:Disconnect();spin=nil end
end
local function stopSweep()
    stopSpin()
    for _,p in ipairs(beams) do pcall(function() p:Destroy() end) end
    table.clear(beams)
    beamLow=nil
end
local function clearRings()
    for ring,tween in pairs(rings) do
        cancel(tween)
        pcall(function() ring:Destroy() end)
        rings[ring]=nil
    end
end
local function clearEffects()
    stopSweep()
    clearRings()
    if folder then folder:Destroy();folder=nil end
end
local function celebrate()
    local flat=CFrame.new(0,6.2,0)*CFrame.Angles(0,0,math.pi/2)
    local ring=glow(Vector3.new(.05,4,4),flat,Enum.PartType.Cylinder,.25)
    local tween=Tween:Create(ring,TweenInfo.new(1.3,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Size=Vector3.new(.05,46,46),Transparency=1})
    rings[ring]=tween
    tween:Play()
    Debris:AddItem(ring,1.4)
end
local function pose(low)
    local a=if low then .6 else workspace:GetServerTimeNow()*.45%(2*math.pi)
    for i,p in ipairs(beams) do
        p.CFrame=CFrame.new(0,43,0)*CFrame.Angles(0,a+(i-1)*math.pi,0)*CFrame.new(41,0,0)
    end
end
local function sweep(low)
    for _,beam in ipairs(beams) do if beam.Parent~=folder or not beam.Parent then stopSweep();break end end
    if #beams==0 then
        for i=1,2 do beams[i]=glow(Vector3.new(74,2.6,2.6),CFrame.new(0,43,0),Enum.PartType.Block,.82) end
    end
    if beamLow==low then return end
    beamLow=low
    stopSpin()
    pose(low)
    -- LowFX settles once and does not write every frame.
    if not low then spin=Run.RenderStepped:Connect(function() pose(false) end) end
end
local function clearTower()
    if added then added:Disconnect();added=nil end
    if removing then removing:Disconnect();removing=nil end
    for part,item in pairs(parts) do restore(item);parts[part]=nil end
    clearEffects()
end
local function findTower()
    if not main() then return nil end
    local harbor=workspace:FindFirstChild("Harbor")
    local model=harbor and harbor:FindFirstChild("Lighthouse")
    return if model and model:IsA("Model") then model else nil
end
local function reconcile(stage)
    local ready,newly={},{}
    for _,part in ipairs(tower:GetDescendants()) do
        if part:IsA("BasePart") then
            local name=part.Name:match("^%a+")
            if name and groups[name] then ready[part]=name end
        end
    end
    for part,item in pairs(parts) do
        if ready[part]~=item.name then restore(item);parts[part]=nil end
    end
    for part,name in pairs(ready) do
        if not parts[part] then
            local item={part=part,name=name,need=groups[name],color=part.Color,material=part.Material,alpha=part.Transparency}
            parts[part]=item
            newly[part]=true
            -- Newly arrived parts reflect the existing stage, no replay.
            apply(item,stage,false)
        end
    end
    return newly
end
local function refresh(scan)
    if stopped then return end
    local saved=player:GetAttribute("Saved")
    local validSaved=type(saved)=="number"
    local stage=Mission.stage(if validSaved then saved else 0)
    local low=player:GetAttribute("LowFX")==true
    local found=findTower()
    local changed=found~=tower
    local stageChanged=stage~=shown
    local lowChanged=low~=lastLow
    if changed then
        clearTower()
        tower=found
        dirty=true
        if tower then
            added=tower.DescendantAdded:Connect(function() dirty=true end)
            removing=tower.DescendantRemoving:Connect(function() dirty=true end)
        end
    end
    if tower then
        if folder and folder.Parent~=workspace then clearEffects() end
        -- Bounded scan handles property-only changes and partial ancestry.
        local newly={}
        if dirty or scan or stageChanged or lowChanged then
            dirty=false
            newly=reconcile(stage)
        end
        if not changed and (stageChanged or lowChanged) then
            local animate=stageChanged and shown>=0 and haveSaved and validSaved and not low
            for part,item in pairs(parts) do if not newly[part] then apply(item,stage,animate) end end
        end
        local lantern=false
        for _,item in pairs(parts) do
            if item.name=="Lantern" then lantern=true;break end
        end
        if low then clearRings() end
        for ring in pairs(rings) do if not ring.Parent then rings[ring]=nil end end
        if not changed and lantern and shown>=0 and haveSaved and validSaved and stage>shown and not low then celebrate() end
        if stage>=#Mission.Stages and lantern then sweep(low) else stopSweep() end
        if not next(parts) then clearEffects() end
    end
    shown,lastLow,haveSaved=stage,low,validSaved
end
local savedSignal=player:GetAttributeChangedSignal("Saved"):Connect(function() refresh(false) end)
local lowSignal=player:GetAttributeChangedSignal("LowFX"):Connect(function() refresh(false) end)
local zoneSignal=player:GetAttributeChangedSignal("MapZone"):Connect(function() refresh(false) end)
local elapsed=0
local heartbeat=Run.Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed>=.25 then
        elapsed%=.25
        refresh(true)
    end
end)
script.Destroying:Connect(function()
    if stopped then return end
    stopped=true
    savedSignal:Disconnect();lowSignal:Disconnect();zoneSignal:Disconnect();heartbeat:Disconnect()
    clearTower()
    tower=nil
end)
refresh(true)
