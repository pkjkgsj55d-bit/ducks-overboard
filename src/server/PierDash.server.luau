-- Runs Pier Dash from accepted movement. Races together, no remotes; earned first finish and full-second improvements pay bounded pet tokens.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local P=require(Rep.Shared.PierDash)
local Watch=require(script.Parent.DeckWatch)
local hasRewards,Rewards=pcall(function() return require(script.Parent.Rewards) end)
local board=Instance.new("Folder")
board.Name="PierDash"
board:SetAttribute("Go",0)       -- when the next race starts, or 0
board:SetAttribute("Waiting",0)  -- how many stand on the pad
board:SetAttribute("Record",0)
board:SetAttribute("RecordName","")
board.Parent=Rep
local runs={}
local rested={}   -- has stepped off the pad since their last race
local watches={}
local function now() return workspace:GetServerTimeNow() end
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
local function race(player,run,t,seen,at)
    if seen=="gone" or t-run.start>P.Limit then stop(player) return end
    if not at then return end
    local start=run.start
    local result=P.step(run,at.x,at.z,seen=="deck")
    if run.start~=start then player:SetAttribute("DashStart",run.start) end
    if result=="gate" then player:SetAttribute("DashLeg",run.leg) end
    if result~="done" then return end
    local seconds=t-run.start
    if hasRewards then Rewards.race(player,"dash",seconds,"Pier Dash") end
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
    if t-last<1/20 then return end
    last=t
    local ready={}
    for _,player in ipairs(Players:GetPlayers()) do
        local w=watches[player]
        if not w or w.character~=player.Character then
            w=Watch.new(player,t)
            watches[player]=w
            if runs[player] then stop(player) end
        end
        local seen,at=Watch.look(w,t)
        local run=runs[player]
        if run then
            w.pad=nil
            race(player,run,t,seen,at)
        elseif seen=="gone" or seen=="lost" then w.pad=nil
        elseif at then
            local on=(seen=="deck" or seen=="step") and P.onPad(at.x,at.z)
            if not on then rested[player]=true end
            w.pad=on
        end
        if w.pad and not runs[player] and rested[player]~=false then table.insert(ready,player) end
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
Players.PlayerRemoving:Connect(function(player) runs[player]=nil rested[player]=nil watches[player]=nil end)
