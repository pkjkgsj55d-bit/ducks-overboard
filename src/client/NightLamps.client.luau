-- Claude coordinated night lighting, attached only to existing authored marker heads.
-- No new parts, route changes, flashes or global Lighting writes. At most six nearby
-- shadowless lights; low effects retains original neon heads with zero added lights.
local Players=game:GetService("Players")
local player=Players.LocalPlayer
local owned,stopped={},false
local function clear()
    for head,light in pairs(owned) do light:Destroy() owned[head]=nil end
end
local function isHead(p)
    return p:IsA("BasePart") and p.Material==Enum.Material.Neon and (
        p.Name:match("^GardenLight_%d+$") or p.Name:match("^WayfindingLamp_%d+$")
        or p.Name:match("^RescueCell%d+Light_%d+$") or p.Name=="Watch light")
end
local function foreignLight(head)
    for _,child in ipairs(head:GetChildren()) do
        if child:IsA("PointLight") and child~=owned[head] then return true end
    end
    return false
end
local function consider(group,pos,picks)
    if not group then return end
    for _,p in ipairs(group:GetChildren()) do
        if isHead(p) and p.LocalTransparencyModifier<.5 and not foreignLight(p) then
            local distance=(p.Position-pos).Magnitude
            if distance<65 then table.insert(picks,{p=p,distance=distance}) end
        end
    end
end
script.Destroying:Connect(function() stopped=true clear() end)
while not stopped do
    local zone=player:GetAttribute("MapZone")
    local character=player.Character
    local body=character and character:FindFirstChildOfClass("Humanoid")
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local gui=player:FindFirstChild("PlayerGui")
    local camera=workspace.CurrentCamera
    local dusk=math.clamp(((player:GetAttribute("Dusk") or 0)-.45)/.4,0,1)
    local visible=(zone==nil or zone=="starter" or zone=="outer") and body and body.Health>0 and root
        and dusk>0 and player:GetAttribute("LowFX")~=true
        and player:GetAttribute("SecretObbyActive")~=true and camera and camera.CameraType~=Enum.CameraType.Scriptable
        and not (gui and (gui:FindFirstChild("HatchCinema") or gui:FindFirstChild("PortalTravel") or gui:FindFirstChild("HarborLoading")))
    if not visible then clear() else
        local picks={}
        local harbor=workspace:FindFirstChild("Harbor")
        if harbor then
            consider(harbor:FindFirstChild("MainSpawnHub"),root.Position,picks)
            consider(harbor:FindFirstChild("StarterRescueExpanse"),root.Position,picks)
        end
        -- Existing coral watch landmark in the outer area, not a new lamp ring.
        local expansion=workspace:FindFirstChild("MapExpansionPreview")
        local outer=expansion and expansion:FindFirstChild("outer")
        if outer and zone=="outer" then
            for _,group in ipairs(outer:GetChildren()) do
                if group:IsA("Model") then consider(group,root.Position,picks) end
            end
        end
        table.sort(picks,function(a,b)
            local ad=a.distance-(if owned[a.p] then 4 else 0)
            local bd=b.distance-(if owned[b.p] then 4 else 0)
            return ad<bd
        end)
        local wanted={}
        for i=1,math.min(6,#picks) do wanted[picks[i].p]=true end
        for head,light in pairs(owned) do
            if not wanted[head] or light.Parent~=head then light:Destroy() owned[head]=nil end
        end
        for head in pairs(wanted) do
            local light=owned[head]
            if not light then
                light=Instance.new("PointLight")
                light.Name,light.Color,light.Range,light.Shadows="Garden dusk glow",head.Color,24,false
                light.Brightness=0 light.Enabled=true
                light.Parent=head
                owned[head]=light
            end
            local distance=(root.Position-head.Position).Magnitude
            light.Brightness=1.05*dusk*math.clamp((65-distance)/20,0,1)
        end
    end
    task.wait(.25)
end
