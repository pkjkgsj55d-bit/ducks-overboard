-- Client-only visual partition for separate portal areas. This does NOT
-- unload replicated instances or modify server collision, queries or network.
-- Main1's starter/outer remain mutually visible because players walk between them.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local M=require(Rep.Shared.MapExpansionPolicy)
local p=Players.LocalPlayer
local entries={}
local activeRoot=nil
local last=0
local stopped=false
local function main(zone) return zone==nil or zone=="" or zone=="starter" or zone=="outer" end
local function groupZone(child)
    local name=child.Name
    if M.Zones[name] then return name end
    local declared=child:GetAttribute("ZoneId")
    if declared=="starter" or (type(declared)=="string" and M.Zones[declared]) then return declared end
    for _,gate in ipairs(M.Gates) do
        if name==gate.id or child:GetAttribute("GateId")==gate.id then return gate.from end
    end
    if name=="StarterLink" or name=="OuterLink" or name=="SpawnHub"
        or name=="Starter Outer Harbor Ferry Boat" or name=="Outer Harbor Return Ferry Boat" then return "starter" end
    return nil
end
local function visible(zone,current)
    if not zone then return true end
    if current~=nil and current~="" and current~="starter" and not M.Zones[current] then return true end
    return zone==current or (main(zone) and main(current))
end
local function property(object)
    if object:IsA("BasePart") then return "LocalTransparencyModifier",1 end
    if object:IsA("BillboardGui") or object:IsA("SurfaceGui") then return "Enabled",false end
    return nil,nil
end
local function conceal(e,object)
    if e.original[object] then return end
    local key,value=property(object)
    if not key then return end
    local was=object[key]
    if was==value then return end
    e.original[object]={key=key,was=was,hidden=value}
    object[key]=value
end
local function release(e,object)
    local v=e.original[object]
    if not v then return end
    e.original[object]=nil
    -- Do not overwrite a concurrent independent local effect.
    -- Deferred ancestry signals can arrive after Parent becomes nil. A
    -- streamed/detached live object still needs its original value on reentry.
    -- A destroyed wrapper may reject property access; the record is already gone.
    pcall(function()
        if object[v.key]==v.hidden then object[v.key]=v.was end
    end)
end
local function forget(group,e)
    if e.added then e.added:Disconnect() end
    if e.removing then e.removing:Disconnect() end
    for object in pairs(e.original) do
        local ok=pcall(release,e,object)
        if not ok then e.original[object]=nil end
    end
    entries[group]=nil
end
local function hide(group)
    -- Keep wrappers until their removal or group teardown. Weak keys can lose
    -- the original alpha while the native world retains its hidden modifier.
    local e={original={}}
    entries[group]=e
    for _,object in ipairs(group:GetDescendants()) do conceal(e,object) end
    e.added=group.DescendantAdded:Connect(function(object)
        if entries[group]==e and object:IsDescendantOf(group) then
            conceal(e,object)
            -- A fully built subtree may be parented all at once.
            for _,child in ipairs(object:GetDescendants()) do conceal(e,child) end
        end
    end)
    e.removing=group.DescendantRemoving:Connect(function(object)
        if entries[group]==e then
            for _,child in ipairs(object:GetDescendants()) do release(e,child) end
            release(e,object)
        end
    end)
end
local function refresh()
    if stopped then return end
    local root=workspace:FindFirstChild("MapExpansionPreview")
    if activeRoot~=root then
        for group,e in pairs(entries) do forget(group,e) end
        activeRoot=root
    end
    if not root then return end
    local current=p:GetAttribute("MapZone")
    for group,e in pairs(entries) do
        if group.Parent~=root or visible(groupZone(group),current) then forget(group,e) end
    end
    for _,group in ipairs(root:GetChildren()) do
        if group:IsA("Model") and not visible(groupZone(group),current) and not entries[group] then hide(group) end
    end
end
local a=p:GetAttributeChangedSignal("MapZone"):Connect(refresh)
local b=Run.Heartbeat:Connect(function(dt)
    last+=dt
    if last>=.25 then last%=.25; refresh() end
end)
script.Destroying:Connect(function()
    stopped=true; a:Disconnect(); b:Disconnect()
    for group,e in pairs(entries) do forget(group,e) end
end)
refresh()
