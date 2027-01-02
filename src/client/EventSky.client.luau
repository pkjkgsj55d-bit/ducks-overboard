-- The red moon, the strange sun and the eclipse: one big disk that stands exactly where the real moon or sun is, so its light
-- and the shadows agree. It belongs to the sky, not to the effects: it stays during waves, menus and Light effects.
local Players=game:GetService("Players")
local Lighting=game:GetService("Lighting")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local E=require(Shared:WaitForChild("WorldEvents"))
local Mood=require(Shared:WaitForChild("PlaceMood"))
local Far=170
local folder,pieces,shown=nil,nil,nil
local function clear()
    if folder then folder:Destroy() end
    folder,pieces,shown=nil,nil,nil
end
local function build(id)
    clear()
    shown=id
    local event=nil
    for _,e in ipairs(E.Events) do if e.id==id then event=e end end
    if not event then return end
    folder=Instance.new("Folder")
    folder.Name="Event sky"
    local function ball(name,color,wide,clear,off)
        local p=Instance.new("Part")
        p.Name,p.Shape,p.Material,p.Color=name,Enum.PartType.Ball,Enum.Material.Neon,color
        p.Size,p.Transparency=Vector3.new(wide,wide,wide),1
        p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
        p.Parent=folder
        table.insert(pieces,{part=p,clear=clear,off=off or 0})
        return p
    end
    pieces={}
    ball("Soft celestial halo",Color3.fromHex(event.secondary),42,.76)
    ball("Celestial disk",Color3.fromHex(event.color),28,.05)
    if id=="eclipse" then ball("Eclipse shadow",Color3.fromHex("263D57"),25,0,5).Material=Enum.Material.SmoothPlastic end
    folder.Parent=workspace
end
local beat=Run.RenderStepped:Connect(function()
    local id=player:GetAttribute("SkyEvent") or ""
    local look=Mood.Events[id]
    if not look or not look.own then
        if folder then clear() end
        return
    end
    if shown~=id then build(id) end
    local camera=workspace.CurrentCamera
    if not pieces or not camera then return end
    local way=if look.night then Lighting:GetMoonDirection() else Lighting:GetSunDirection()
    -- Hidden below the horizon, and while a hatching scene borrows the camera.
    local gui=player:FindFirstChild("PlayerGui")
    local hidden=player:GetAttribute("SecretObbyActive")==true or camera.CameraType==Enum.CameraType.Scriptable
        or (gui~=nil and (gui:FindFirstChild("HatchCinema") or gui:FindFirstChild("PortalTravel") or gui:FindFirstChild("HarborLoading"))~=nil)
    local k=if way.Y<.04 or hidden then 0 else player:GetAttribute("SkyPower") or 0
    -- A low sun would hide behind the piers, so its disk never stands lower than about 16 degrees.
    if not look.night and way.Y<.28 and way.X^2+way.Z^2>1e-6 then way=Vector3.new(way.X,0,way.Z).Unit*.96+Vector3.new(0,.28,0) end
    local eye=camera.CFrame.Position
    for _,p in ipairs(pieces) do
        local clear=1-(1-p.clear)*k
        if p.part.Transparency~=clear then p.part.Transparency=clear end
        if k>0 then p.part.Position=eye+way*(Far-p.off*3)+Vector3.new(p.off*.4,-p.off*.3,0) end
    end
end)
script.Destroying:Connect(function() beat:Disconnect() clear() end)
