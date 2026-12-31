-- Server-only network/physical adapter. The private transit coordinator owns
-- movement, earned map history and final permission; this adapter never mints unlocks.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local C=require(Rep.Shared.Config)
local M=require(Rep.Shared.MapExpansionPolicy)
local S=require(script.Parent.MapExpansionSession)
local E=require(script.Parent.AcceptedMovementEvidence)
local Product=require(script.Parent.FastTravelProduct)
local Service=require(script.Parent.FastTravelService)
local Dock=Rep:WaitForChild("Dock")
local function remote(name)
    local r=Dock:FindFirstChild(name)
    if r then assert(r:IsA("RemoteEvent")); return r end
    r=Instance.new("RemoteEvent");r.Name=name;r.Parent=Dock
    return r
end
local Action=remote("FastTravelAction")
local State=remote("FastTravelState")
-- No Marketplace calls or purchase prompts in the shipped zero-ID practice place.
local Run=game:GetService("RunService")
local configuredId=if game.GameId>0 and not Run:IsStudio() then Product.GamePassId else 0
local market=if configuredId>0 then game:GetService("MarketplaceService") else nil
local function body(pl)
    local char=pl.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local r=char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and r and hum.Health>0 and not r.Anchored) then return nil,nil,nil end
    return char,hum,r
end
local function movement(pl,zone)
    local proof=E.read(pl)
    local char,hum,r=body(pl)
    if not proof or not r or proof.characterIdentity~=char or proof.zone~=zone or not proof.supported or proof.supportKind~="deck" then return nil end
    local p=r.Position
    local feet=C.feet(r,hum)
    if math.abs(p.X-proof.x)>1.5 or math.abs(p.Z-proof.z)>1.5 or math.abs(feet-proof.feetY)>.8
        or feet<5.55 or feet>7.25 or not M.onWalkable(zone,p.X,p.Z) then return nil end
    local expansion=workspace:FindFirstChild("MapExpansionPreview")
    local sources={}
    if zone=="starter" then
        local harbor=workspace:FindFirstChild("Harbor")
        if harbor then table.insert(sources,harbor) end
        local link=expansion and expansion:FindFirstChild("StarterLink")
        if link then table.insert(sources,link) end
    else
        local map=expansion and expansion:FindFirstChild(zone)
        if map then table.insert(sources,map) end
    end
    if #sources==0 then return nil end
    local cast=RaycastParams.new()
    cast.FilterType=Enum.RaycastFilterType.Include
    cast.FilterDescendantsInstances=sources
    local depth=math.max(.2,p.Y-feet+1.2)
    local hit=workspace:Raycast(p,Vector3.new(0,-depth,0),cast)
    if not hit or hit.Instance.CanCollide~=true or math.abs(hit.Position.Y-M.Floor)>.12 then return nil end
    local function mover(arrival)
        local current,health,root=body(pl)
        if not root or current~=char then return false end
        local offset=root.Position.Y-C.feet(root,health)
        if not (offset==offset and offset>=1 and offset<=8) then return false end
        root.AssemblyLinearVelocity=Vector3.zero
        root.AssemblyAngularVelocity=Vector3.zero
        root.CFrame=CFrame.new(arrival.x,M.Floor+offset+.18,arrival.z)
        return true
    end
    return {x=p.X,z=p.Z,feetY=feet,grounded=true},mover
end
local api=Service.new({session=S,market=market,productId=configuredId,movement=movement,
    clock=os.clock,send=function(pl,state) State:FireClient(pl,state) end})
local function join(pl)
    api.join(pl)
    pl:GetAttributeChangedSignal("MapTransitGeneration"):Connect(function() if pl.Parent then api.project(pl) end end)
    if market then
        task.spawn(function() if pl.Parent then api.handle(pl,"state") end end)
        pl.CharacterAdded:Connect(function() task.spawn(function() if pl.Parent then api.handle(pl,"state") end end) end)
    end
end
Players.PlayerAdded:Connect(join)
for _,pl in ipairs(Players:GetPlayers()) do join(pl) end
Players.PlayerRemoving:Connect(api.leave)
Action.OnServerEvent:Connect(api.handle)
if market then market.PromptGamePassPurchaseFinished:Connect(api.purchaseFinished) end
