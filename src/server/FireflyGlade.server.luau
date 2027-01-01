-- Runs Firefly Glade from movement the harbor has accepted. Everyone on the pad when the countdown ends plays as one team. No remotes; rewards use only completed accepted levels.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
if not Rep.Shared:FindFirstChild("MapExpansionPolicy") then return end -- this version has no Harbor Exchange
local F=require(Rep.Shared.FireflyGlade)
local M=require(Rep.Shared.MapExpansionPolicy)
local Watch=require(script.Parent.DeckWatch)
local hasRewards,Rewards=pcall(function() return require(script.Parent.Rewards) end)
-- Do not start a game where the actual current map lacks supported sites.
local outer=M.Zones.outer
if not Watch.ready or not outer or outer.x~=F.Center.x or outer.z~=F.Center.z or not M.onWalkable("outer",F.Pad.x,F.Pad.z) then return end
for _,s in ipairs(F.Spots) do if not M.onWalkable("outer",s.x,s.z) then return end end
local Evidence=require(script.Parent.AcceptedMovementEvidence)
local random=Random.new()
local function pick(n) return random:NextInteger(1,n) end
local board=Instance.new("Folder")
board.Name="FireflyGlade"
board:SetAttribute("Go",0)       -- when the next game starts, or 0
board:SetAttribute("Waiting",0)  -- how many stand on the pad
board:SetAttribute("Level",0)    -- 0 while nobody plays
board:SetAttribute("Caught",0)
board:SetAttribute("Need",0)
board:SetAttribute("Ends",0)
board:SetAttribute("Flies","")
board:SetAttribute("Best",0)     -- the highest level finished on this server
board:SetAttribute("BestName","")
board.Parent=Rep
local round=nil
local team={}
local restUntil=0
local rested={}   -- has stepped off the pad since their last game
local watches={}
local function show()
    board:SetAttribute("Flies",F.pack(round.flies))
    board:SetAttribute("Caught",round.caught)
    board:SetAttribute("Need",F.need(round.level,round.size))
    board:SetAttribute("Ends",round.ends)
    board:SetAttribute("Level",round.level)
end
local function drop(player)
    team[player]=nil
    if round then round.contributors[player]=nil end
    if player.Parent then player:SetAttribute("GladeIn",false) end
end
local function finish(t)
    local done=round.level-1
    local first,others
    for _,player in ipairs(round.players) do
        if not team[player] then continue end
        player:SetAttribute("GladeLevel",done)
        player:SetAttribute("GladeBest",math.max(player:GetAttribute("GladeBest") or 0,done))
        if first then others=true else first=player end
    end
    if first and done>board:GetAttribute("Best") then
        board:SetAttribute("BestName",if others then first.DisplayName.." and friends" else first.DisplayName)
        board:SetAttribute("Best",done)
    end
    for player in pairs(table.clone(team)) do drop(player) end
    round,restUntil=nil,t+3
    board:SetAttribute("Flies","")
    board:SetAttribute("Level",0)
end
local function begin(players,t)
    round=F.new(#players,t,pick)
    round.players=players
    round.contributors={}
    for _,player in ipairs(players) do
        team[player]=true
        rested[player]=false
        player:SetAttribute("GladeCount",0)
        player:SetAttribute("GladeLevel",0)
        player:SetAttribute("GladeIn",true)
    end
    show()
end
local function awardLevel()
    local level=round.level-1
    if hasRewards then
        for player in pairs(round.contributors) do
            -- Re-read current private authority at the completed level. A
            -- contributor who left, died, warped, entered a portal/obby or
            -- is no longer on the Outer glade's real deck cannot receive it.
            local w=watches[player]
            local at=if team[player] and w and w.character==player.Character then Evidence.read(player) else nil
            if at and at.zone=="outer" and at.characterIdentity==player.Character
                and at.supported and at.supportKind=="deck" and not F.away(at.x,at.z)
                and M.onWalkable("outer",at.x,at.z) then
                Rewards.level(player,"glade",level,"Firefly Glade level "..level)
            end
        end
    end
    table.clear(round.contributors)
end
local last=0
Run.Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t-last<1/20 then return end
    last=t
    local ready={}
    local changed=false
    for _,player in ipairs(Players:GetPlayers()) do
        local w=watches[player]
        if not w or w.character~=player.Character then
            w=Watch.new(player,t,"outer")
            watches[player]=w
            if team[player] then drop(player) end
        end
        local seen,at=Watch.look(w,t)
        if team[player] then
            w.pad=nil
            if seen=="gone" or at and F.away(at.x,at.z) then drop(player)
            elseif seen=="deck" and M.onWalkable("outer",at.x,at.z) then
                local result=F.touch(round,at.x,at.z,t,pick)
                if result then
                    changed=true
                    round.contributors[player]=true
                    player:SetAttribute("GladeCount",(player:GetAttribute("GladeCount") or 0)+1)
                    if result=="level" then awardLevel() end
                end
            end
        elseif seen=="gone" or seen=="lost" then w.pad=nil
        elseif at then
            local on=(seen=="deck" or seen=="step") and M.onWalkable("outer",at.x,at.z) and F.onPad(at.x,at.z)
            if not on then rested[player]=true end
            w.pad=on
        end
        if w.pad and not team[player] and rested[player]~=false then table.insert(ready,player) end
    end
    if board:GetAttribute("Waiting")~=#ready then board:SetAttribute("Waiting",#ready) end
    if round then
        if t>=round.ends or not next(team) then finish(t) elseif changed then show() end
        return
    end
    local go=board:GetAttribute("Go")
    if #ready==0 or t<restUntil then
        if go~=0 then board:SetAttribute("Go",0) end
    elseif go==0 then
        board:SetAttribute("Go",t+F.Gather)
    elseif t>=go then
        board:SetAttribute("Go",0)
        begin(ready,t)
    end
end)
Players.PlayerRemoving:Connect(function(player)
    team[player]=nil;rested[player]=nil;watches[player]=nil
    if round then round.contributors[player]=nil end
end)
