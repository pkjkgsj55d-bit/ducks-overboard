-- Large local wave SCALE preview. Not server hazards or movement authority.
-- Visuals are scoped to an expanded camera region, never affect starter.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local M=require(Rep.Shared.MapExpansionPolicy)
local player=Players.LocalPlayer
local folder=nil
local shown=nil
local waves={}
local function cleanup()
    if folder then folder:Destroy(); folder=nil end
    table.clear(waves)
    shown=nil
end
local function block(name)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
    p.Material=Enum.Material.SmoothPlastic
    p.Transparency=1
    p.Parent=folder
    return p
end
local function prepare(id)
    cleanup()
    shown=id
    folder=Instance.new("Folder")
    folder.Name="LocalLargeWaveScalePreview"
    folder.Parent=workspace
    for _=1,#M.Zones[id].routes do
        table.insert(waves,{body=block("Swell body"),shoulder=block("Swell shoulder"),foam=block("Foam crest"),detail=block("Foam streak")})
    end
end
local function hide(parts)
    for _,p in pairs(parts) do p.Transparency=1 end
end
local function pose(parts,w)
    -- Actual preview top is deck + class clearance: 20,30,44 studs.
    local color=Color3.fromHex(w.color)
    local origin=Vector3.new(w.x,0,w.z)
    local function cf(y,shift)
        local p=origin+Vector3.new(-w.dx*shift,y,-w.dz*shift)
        return CFrame.lookAt(p,p+Vector3.new(w.dx,0,w.dz))
    end
    local lower=(w.height+3)*.62
    local upper=w.height+3-lower
    parts.body.Size=Vector3.new(w.span,lower,w.width)
    parts.body.CFrame=cf(3+lower/2,0)
    parts.body.Color=color
    parts.body.Transparency=.18
    parts.shoulder.Size=Vector3.new(w.span*.98,upper,w.width*.55)
    parts.shoulder.CFrame=cf(3+lower+upper/2,1.05)
    parts.shoulder.Color=color:Lerp(Color3.fromRGB(210,241,255),.25)
    parts.shoulder.Transparency=.22
    parts.foam.Size=Vector3.new(w.span*.99,.82,w.width*.64)
    parts.foam.CFrame=cf(6+w.height-.41,1.7)
    parts.foam.Color=Color3.fromRGB(223,248,255)
    parts.foam.Transparency=.13
    parts.detail.Size=Vector3.new(w.span*.96,.4,.35)
    parts.detail.CFrame=cf(3+lower+.2,2.45)
    parts.detail.Color=Color3.fromRGB(175,225,246)
    parts.detail.Transparency=.38
end
local last=0
local connection=Run.Heartbeat:Connect(function()
    local time=workspace:GetServerTimeNow()
    if time-last<1/30 then return end
    last=time
    local cam=workspace.CurrentCamera
    local p=cam and cam.CFrame.Position
    local id=if p and cam.CameraType~=Enum.CameraType.Scriptable and player:GetAttribute("LowFX")~=true then M.visualZone(p.X,p.Z) else nil
    -- The first playable outer route is calm. Do not depict unimplemented
    -- giant hazards as live danger, and do not simulate any outside a preview.
    if player:GetAttribute("MapZone")=="outer" then id=nil end
    if not id then
        if folder then cleanup() end
        return
    end
    if id~=shown then prepare(id) end
    for i,parts in ipairs(waves) do
        local w=M.waveAt(id,i,time)
        if w then pose(parts,w) else hide(parts) end
    end
end)
script.Destroying:Connect(function() connection:Disconnect(); cleanup() end)
