-- Runs Lantern Echo from accepted movement. One player at a time, no remotes; earned new best rounds pay bounded pet tokens.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local E=require(Rep.Shared.LanternEcho)
local Watch=require(script.Parent.DeckWatch)
local hasRewards,Rewards=pcall(function() return require(script.Parent.Rewards) end)
local random=Random.new()
local board=Instance.new("Folder")
board.Name="LanternEcho"
board:SetAttribute("Phase","Idle") -- Idle, Watch, Walk or Over
board:SetAttribute("Lit",0)
board:SetAttribute("Flash",0)
board:SetAttribute("Round",0)
board:SetAttribute("Player","")
board.Parent=Rep
local function now() return workspace:GetServerTimeNow() end
local game1=nil
local restUntil=0
local watches={}
local waiting={} -- when each player reached the middle; they must step off it between games
local function light(pad)
    board:SetAttribute("Lit",pad)
    board:SetAttribute("Flash",board:GetAttribute("Flash")+1)
end
local function watch(g,t)
    E.grow(g.run,random:NextInteger(1,3))
    g.phase,g.shown,g.nextAt="Watch",0,t+.9
    board:SetAttribute("Round",#g.run.pattern)
    board:SetAttribute("Phase","Watch")
end
local function finish(g,t)
    local score=E.score(g.run)
    if g.player.Parent then
        if hasRewards then Rewards.level(g.player,"echo",score,"Lantern Echo round "..score) end
        g.player:SetAttribute("EchoScore",score)
        g.player:SetAttribute("EchoBest",math.max(g.player:GetAttribute("EchoBest") or 0,score))
        waiting[g.player]=math.huge
    end
    board:SetAttribute("Lit",0)
    board:SetAttribute("Round",score)
    board:SetAttribute("Phase","Over")
    game1,restUntil=nil,t+3
end
local function play(g,t,seen,at)
    if seen=="gone" or at and E.away(at.x,at.z) then finish(g,t) return end
    if at and seen~="air" then g.at=at end
    if g.phase=="Watch" then
        if t<g.nextAt then return end
        if g.on then
            g.on=false
            board:SetAttribute("Lit",0)
            g.nextAt=t+.16
        elseif g.shown<#g.run.pattern then
            g.shown+=1
            g.on=true
            light(g.run.pattern[g.shown])
            g.nextAt=t+E.beat(#g.run.pattern)
        else
            -- Already standing on the first tile counts as stepping on it. Any other tile is ignored until they move.
            local pad=g.at and E.padAt(g.at.x,g.at.z)
            g.phase,g.pad,g.deadline="Walk",if pad==g.run.pattern[1] then nil else pad,t+E.Patience
            board:SetAttribute("Phase","Walk")
        end
        return
    end
    if t>g.deadline then finish(g,t) return end
    if seen~="deck" then return end
    local pad=E.padAt(at.x,at.z)
    if pad==g.pad then return end
    g.pad=pad
    if not pad then board:SetAttribute("Lit",0) return end
    local result=E.press(g.run,pad)
    if result=="wrong" then finish(g,t) return end
    light(pad)
    g.deadline=t+E.Patience
    if result=="round" then watch(g,t) end
end
local last=0
Run.Heartbeat:Connect(function()
    local t=now()
    if t-last<1/20 then return end
    last=t
    local looks={}
    for _,player in ipairs(Players:GetPlayers()) do
        local w=watches[player]
        if not w or w.character~=player.Character then
            if game1 and game1.player==player then finish(game1,t) end
            w=Watch.new(player,t)
            watches[player]=w
        end
        local seen,at=Watch.look(w,t)
        if seen=="gone" or seen=="lost" then w.at=nil elseif at then w.at=if seen=="air" then nil else at end
        looks[player]={seen,at,w.at}
    end
    if game1 then
        local look=looks[game1.player] or {"gone"}
        play(game1,t,look[1],look[2])
        return
    end
    if t<restUntil then return end
    if board:GetAttribute("Phase")=="Over" then
        board:SetAttribute("Phase","Idle")
        board:SetAttribute("Player","")
    end
    for _,player in ipairs(Players:GetPlayers()) do
        local at=looks[player] and looks[player][3]
        if at and E.inMiddle(at.x,at.z) then
            waiting[player]=waiting[player] or t
            if t-waiting[player]>=.6 then
                game1={player=player,run=E.new(),on=false}
                board:SetAttribute("Player",player.Name)
                watch(game1,t)
                return
            end
        else
            waiting[player]=nil
        end
    end
end)
Players.PlayerRemoving:Connect(function(player)
    waiting[player]=nil
    watches[player]=nil
    if game1 and game1.player==player then finish(game1,now()) waiting[player]=nil end
end)
