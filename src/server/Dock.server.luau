local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local Analytics=game:GetService("AnalyticsService")
local C=require(Rep.Shared.Config)
local R=require(Rep.Shared.Rescue)
local Profiles=require(script.Parent.Profiles)
local Pet=require(script.Parent.PetService)
local Net=Rep.Dock
local epoch=workspace:GetServerTimeNow()
local crew={count=0,untilTime=0}
local roster={}
local Physics=game:GetService("PhysicsService")
local group="Rescuers"
if not Physics:IsCollisionGroupRegistered(group) then Physics:RegisterCollisionGroup(group) end
Physics:CollisionGroupSetCollidable(group,group,false)
local function noShoving(obj)
    if obj:IsA("BasePart") then obj.CollisionGroup=group end
end
local function now() return workspace:GetServerTimeNow()-epoch end
local function publishCrew()
    Net:SetAttribute("Tally",crew.count)
    Net:SetAttribute("Bright",crew.untilTime)
end
publishCrew()
Net:SetAttribute("Epoch",epoch)
local function signal(player,p,key)
    if p.logged[key] then return end
    p.logged[key]=true
    if Run:IsStudio() then print("[Ducks] "..key) end
    if C.AnalyticsEnabled and game.GameId~=0 and not Run:IsStudio() then
        task.spawn(function()
            local ok=pcall(function() Analytics:LogCustomEvent(player,key,1) end)
            if not ok then warn("[Ducks] Analytics unavailable") end
        end)
    end
end
local function bits(data,count)
    local t={}
    for i=1,count do t[i]=if data[i] then "1" else "0" end
    return table.concat(t)
end
local function sync(player,p)
    local flock={}
    for i,id in ipairs(p.flock) do flock[i]=tostring(C.Spots[id].kind) end
    player:SetAttribute("Flock",table.concat(flock,","))
    player:SetAttribute("Taken",bits(p.taken,#C.Spots))
    player:SetAttribute("Album",bits(p.seen,#C.Birds))
    player:SetAttribute("Saved",p.total)
    player:SetAttribute("Score",p.points)
    player:SetAttribute("Best",p.best)
    player:SetAttribute("Trim",p.trim)
end
local function dock(p,root,t)
    root.AssemblyLinearVelocity=Vector3.zero
    root.AssemblyAngularVelocity=Vector3.zero
    root.CFrame=CFrame.new(0,10,0)
    p.last,p.inAirSince=nil,nil
    p.waitUntil=t+.42
end
local function prepare(player,p,model)
    local human=model:FindFirstChildOfClass("Humanoid")
    local root=model:FindFirstChild("HumanoidRootPart")
    if not human or not root or human.Health<=0 then return end
    if p.character~=model then
        Pet.cancel(player)
        p.character=model
        if p.onPart then p.onPart:Disconnect() end
        p.onPart=model.DescendantAdded:Connect(noShoving)
        for _,obj in model:GetDescendants() do noShoving(obj) end
        p.last,p.inAirSince=nil,nil
        p.ground=nil
        human.WalkSpeed=C.Speed
        human.UseJumpPower=true
        human.JumpPower=58
        R.release(p,C,now(),false)
        sync(player,p)
        signal(player,p,"Spawn")
    end
    return root,human
end
local function update(player,p,t)
    if R.refresh(p,t) then sync(player,p) end
    if not player.Character then Pet.cancel(player); return end
    if t<p.waitUntil then return end
    local root,human=prepare(player,p,player.Character)
    if not root then Pet.cancel(player); return end
    local pos=root.Position
    local x,y,z=pos.X,pos.Y,pos.Z
    local ok,credit=R.validStep(p.last,x,y,z,t)
    if not ok or y>23 then
        Pet.cancel(player)
        local lost=R.release(p,C,t,false)
        dock(p,root,t)
        sync(player,p)
        Net.Feedback:FireClient(player,"Splash",lost)
        return
    end
    local previous=p.last
    p.last={x=x,y=y,z=z,time=t,credit=credit or 11}
    if human.FloorMaterial~=Enum.Material.Air and y>=7 and y<11 then p.ground=y end
    local jump=y-(p.ground or 9)
    if jump>1 then
        p.inAirSince=p.inAirSince or t
        if t-p.inAirSince>.95 then
            Pet.cancel(player)
            local lost=R.release(p,C,t,false)
            dock(p,root,t)
            sync(player,p)
            Net.Feedback:FireClient(player,"Splash",lost)
            return
        end
    else p.inAirSince=nil end
    Pet.tick(player,p,sync)
    local event,value,score=R.step(p,C,crew,t,x,y,z,jump,previous,function() return Pet.shield(player,p) end)
    if not event then return end
    if event=="Splash" or event=="Wave" then Pet.cancel(player); dock(p,root,t) end
    if event=="Home" then
        publishCrew()
        Pet.bank(player,value)
        p.trips+=1
        if p.trips==2 then signal(player,p,"SecondBank") end
        if value==C.Limit then signal(player,p,"FullFlock") end
    end
    if event=="Found" and p.trips>0 then signal(player,p,"SecondTrip") end
    signal(player,p,event)
    sync(player,p)
    Net.Feedback:FireClient(player,event,value,score)
end
Net.Trim.OnServerEvent:Connect(function(player,index)
    local p=roster[player]
    if not p or not p.ready or now()<p.nextTrim then return end
    p.nextTrim=now()+.4
    if typeof(index)=="number" and R.setTrim(p,index) then player:SetAttribute("Trim",p.trim) end
end)
local function join(player)
    if roster[player] then return end
    local p=R.new()
    p.waitUntil,p.nextTrim,p.trips,p.logged=0,0,0,{}
    roster[player]=p
    -- Hold a newly spawned character only for the duration of a live profile load.
    local held
    local function hold(model)
        local root=model:WaitForChild("HumanoidRootPart",5)
        if root and not p.ready and roster[player]==p and not root.Anchored then
            root.Anchored=true
            held=root
        end
    end
    local holdConnection=player.CharacterAdded:Connect(hold)
    if player.Character then task.spawn(hold,player.Character) end
    Profiles.load(player,p)
    Pet.join(player,p)
    holdConnection:Disconnect()
    if held and held.Parent then held.Anchored=false end
    if not player.Parent or roster[player]~=p then return end
    sync(player,p)
    p.ready=true
end
Pet.install(roster,sync)
Players.PlayerAdded:Connect(join)
for _,pl in ipairs(Players:GetPlayers()) do task.spawn(join,pl) end
local pending=0
Players.PlayerRemoving:Connect(function(player)
    local p=roster[player]
    roster[player]=nil
    if p then
        if p.onPart then p.onPart:Disconnect() end
        pending+=1
        Pet.leave(player)
        Profiles.flush(player,p)
        pending-=1
    end
end)
game:BindToClose(function()
    for pl,p in pairs(roster) do
        pending+=1
        task.spawn(function()
            Pet.leave(pl)
            Profiles.flush(pl,p)
            pending-=1
        end)
    end
    local deadline=os.clock()+25
    while pending>0 and os.clock()<deadline do task.wait(.1) end
end)
task.spawn(function()
    while true do
        task.wait(75)
        for pl,p in pairs(roster) do task.spawn(Profiles.flush,pl,p) end
    end
end)
local last=0
Run.Heartbeat:Connect(function()
    local t=now()
    if t-last<1/30 then return end
    last=t
    for pl,p in pairs(roster) do
        if p.ready then update(pl,p,t) end
    end
end)
print("[Ducks] Server ready",#C.Spots)
