-- Local camera occlusion fallback for the invisible authored spawn deck.
-- Do not move the avatar, change the map, or replace Roblox's camera controls.
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Rep=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local Shared=Rep:WaitForChild("Shared")
local C=require(Shared:WaitForChild("Config"))
local M=require(Shared:WaitForChild("MapExpansionPolicy"))
local NAME="DucksSpawnDeckCameraClearance"
local V=Vector3.new
local model=nil
local cast=nil
local function blocked()
    local zone=player:GetAttribute("MapZone")
    if zone~=nil and zone~="starter" then return true end
    if player:GetAttribute("SecretObbyActive")==true or player:GetAttribute("MapTransitActive")==true then return true end
    local t=player:GetAttribute("PortalTransition")
    if type(t)=="string" and t:find("|loading|",1,true) then return true end
    local gui=player:FindFirstChildOfClass("PlayerGui")
    return gui and (gui:FindFirstChild("HatchCinema") or gui:FindFirstChild("HarborLoading") or gui:FindFirstChild("PortalTravel"))~=nil
end
local function support(hit,hub)
    local part=hit and hit.Instance
    return part and part:IsA("BasePart") and part.Parent==hub and part.Name=="GrandWalkable_003"
        and part.Anchored and part.CanCollide and part.CanQuery and hit.Normal.Y>=.9
end
Run:BindToRenderStep(NAME,Enum.RenderPriority.Camera.Value+2,function()
    if blocked() then return end
    local camera=workspace.CurrentCamera
    local character=player.Character
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local human=character and character:FindFirstChildOfClass("Humanoid")
    if not camera or camera.CameraType~=Enum.CameraType.Custom or not character or not character:IsDescendantOf(workspace)
        or not root or not root:IsA("BasePart") or not human or human.Health<=0 or camera.CameraSubject~=human
        or player.CameraMode==Enum.CameraMode.LockFirstPerson then return end
    local at=root.Position
    if M.hubDistrict(at.X,at.Z)~="spawn" or math.abs(root.AssemblyLinearVelocity.Y)>4 then return end
    local feet=C.feet(root,human)
    local eye,focus=camera.CFrame.Position,camera.Focus.Position
    local ray=eye-focus
    if eye.Y>=feet+.5 or ray.Magnitude<=1.5 or ray.Y>=-.01 or (focus-at).Magnitude>8
        or camera.CFrame.LookVector:Dot((focus-eye).Unit)<.98 then return end
    local harbor=workspace:FindFirstChild("Harbor")
    local hub=harbor and harbor:FindFirstChild("MainSpawnHub")
    if hub~=model then
        model=hub;cast=nil
        if hub then
            cast=RaycastParams.new();cast.FilterType=Enum.RaycastFilterType.Include
            cast.FilterDescendantsInstances={hub};cast.RespectCanCollide=true
        end
    end
    if not model or not model:IsDescendantOf(workspace) then return end
    local ground=workspace:Raycast(at,V(0,-(at.Y-feet+.7),0),cast)
    if not support(ground,model) or math.abs(ground.Position.Y-feet)>.45 then return end
    -- Only an actual collision segment from the standard camera focus to its
    -- proposed eye can trigger the fallback. The player's aim is unchanged;
    -- shorten the orbit on that ray, keeping the near plane above deck art.
    local hit=workspace:Raycast(focus,ray,cast)
    if not support(hit,model) or hit.Instance~=ground.Instance or math.abs(hit.Position.Y-ground.Position.Y)>.1 then return end
    local direction=ray.Unit
    local clearance=.46/math.max(.001,-direction.Y)
    local distance=(hit.Position-focus).Magnitude-clearance
    -- A very low focus may have no usable third-person radius above the deck. Keep the native orbit rather than force first person.
    if distance<=1.5 or distance>=ray.Magnitude then return end
    camera.CFrame=camera.CFrame+(focus+direction*distance-eye)
end)
script.Destroying:Connect(function() Run:UnbindFromRenderStep(NAME);model=nil;cast=nil end)
