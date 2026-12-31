-- Runs Pier Dash from server-seen positions. Anyone on the pad when the countdown ends races together. No remotes, no rewards.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local P=require(Rep.Shared.PierDash)
local board=Instance.new("Folder")
board.Name="PierDash"
board:SetAttribute("Go",0)       -- when the next race starts, or 0
board:SetAttribute("Waiting",0)  -- how many stand on the pad
board:SetAttribute("Record",0)
board:SetAttribute("RecordName","")
board.Parent=Rep
local runs={}
local rested={}   -- has stepped off the pad since their last race
local function now() return workspace:GetServerTimeNow() end
local function stand(player)
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local human=char and char:FindFirstChildOfClass("Humanoid")
    if not root or not human or human.Health<=0 then return nil end
    if player:GetAttribute("SecretObbyActive")==true or (player:GetAttribute("MapZone") or "starter")~="starter" then return nil end
    return root.Position
end
local function stop(player)
    runs[player]=nil
    player:SetAttribute("DashLeg",0)
end
local function begin(racers,t)
    local heat={places=0,size=#racers}
    for _,player in ipairs(racers) do
        local run=P.new(t)
        run.heat=heat
        runs[player]=run
        rested[player]=false
        player:SetAttribute("DashPlace",0)
        player:SetAttribute("DashTime",0)
        player:SetAttribute("DashSize",heat.size)
        player:SetAttribute("DashStart",t)
        player:SetAttribute("DashLeg",1)
    end
end
local function race(player,run,t)
    if not player.Parent then runs[player]=nil return end
    if t-run.start>P.Limit then stop(player) return end
    local at=stand(player)
    if not at then
        -- Between lives there is no body for a moment. Leaving the harbor for another place ends the race.
        if player:GetAttribute("SecretObbyActive")==true or (player:GetAttribute("MapZone") or "starter")~="starter" then stop(player) end
        run.x,run.z=nil,nil
        return
    end
    local start=run.start
    local result=P.step(run,at.X,at.Z)
    if run.start~=start then player:SetAttribute("DashStart",run.start) end
    if result=="gate" then player:SetAttribute("DashLeg",run.leg) end
    if result~="done" then return end
    local seconds=t-run.start
    run.heat.places+=1
    player:SetAttribute("DashTime",seconds)
    player:SetAttribute("DashPlace",run.heat.places)
    local best=player:GetAttribute("DashBest") or 0
    if best==0 or seconds<best then player:SetAttribute("DashBest",seconds) end
    local record=board:GetAttribute("Record")
    if record==0 or seconds<record then
        board:SetAttribute("RecordName",player.DisplayName)
        board:SetAttribute("Record",seconds)
    end
    stop(player)
end
local last=0
Run.Heartbeat:Connect(function()
    local t=now()
    if t-last<1/15 then return end
    last=t
    for player,run in pairs(runs) do race(player,run,t) end
    local ready={}
    for _,player in ipairs(Players:GetPlayers()) do
        local at=not runs[player] and stand(player)
        if at and at.Y>6 and at.Y<16 and P.onPad(at.X,at.Z) then
            if rested[player]~=false then table.insert(ready,player) end
        elseif at then rested[player]=true end
    end
    if board:GetAttribute("Waiting")~=#ready then board:SetAttribute("Waiting",#ready) end
    local go=board:GetAttribute("Go")
    if #ready==0 then
        if go~=0 then board:SetAttribute("Go",0) end
    elseif go==0 then
        board:SetAttribute("Go",t+P.Gather)
    elseif t>=go then
        board:SetAttribute("Go",0)
        begin(ready,t)
    end
end)
Players.PlayerRemoving:Connect(function(player) runs[player]=nil rested[player]=nil end)
