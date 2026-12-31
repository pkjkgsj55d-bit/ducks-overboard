-- Server-clock large wave depiction. Only the southern Outer lane is live.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local M=require(Rep.Shared.MapExpansionPolicy)
local H=require(Rep.Shared.Main1HazardRules)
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
local function prepare(id,live)
    cleanup()
    shown=id..(if live then ":live" else ":preview")
    folder=Instance.new("Folder")
    folder.Name="LocalLargeWaveScalePreview"
    folder.Parent=workspace
    for i=1,#M.Zones[id].routes do
        if not live or i==H.Lane then
            waves[i]={body=block("Swell body"),shoulder=block("Swell shoulder"),foam=block("Foam crest"),detail=block("Foam streak")}
        end
    end
end
local function hide(parts)
    for _,p in pairs(parts) do p.Transparency=1 end
end
local function pose(parts,w,live,low)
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
    if live then
        -- Exact live swept band and required height: upper silhouette spans
        -- the full collision width, rather than a decorative narrower crest.
        parts.shoulder.Size=Vector3.new(w.span,upper,w.width)
        parts.shoulder.CFrame=cf(3+lower+upper/2,0)
        parts.foam.Size=Vector3.new(w.span,.82,w.width)
        parts.foam.CFrame=cf(6+w.height-.41,0)
        if low then
            parts.body.Size=Vector3.new(w.span,w.height+3,w.width)
            parts.body.CFrame=cf(3+(w.height+3)/2,0)
            parts.shoulder.Transparency=1
            parts.detail.Transparency=1
        end
    end
end
local last=0
local connection=Run.Heartbeat:Connect(function()
    local time=workspace:GetServerTimeNow()
    if time-last<1/30 then return end
    last=time
    local cam=workspace.CurrentCamera
    local p=cam and cam.CFrame.Position
    local low=player:GetAttribute("LowFX")==true
    local root=workspace:FindFirstChild("MapExpansionPreview")
    local inOuter=player:GetAttribute("MapZone")=="outer"
    local inStorm=player:GetAttribute("MapZone")=="stormglass"
    local live=inOuter and root and root:GetAttribute("HazardsWired")==true
    local id=if live and cam then "outer" elseif not inOuter and not inStorm and p and cam.CameraType~=Enum.CameraType.Scriptable and not low and not (root and root:GetAttribute("HazardsWired")==true) then M.visualZone(p.X,p.Z) else nil
    if not id then
        if folder then cleanup() end
        return
    end
    if id..(if live then ":live" else ":preview")~=shown then prepare(id,live) end
    for i,parts in pairs(waves) do
        local w=M.waveAt(id,i,time)
        if w then pose(parts,w,live,low) else hide(parts) end
    end
end)
script.Destroying:Connect(function() connection:Disconnect(); cleanup() end)
