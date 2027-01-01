-- Only fresh accepted dry-deck evidence for the matching character and zone.
-- Discovery is visible after a successful token receipt, never before it.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local S=require(Rep.Shared.Secrets)
local M=require(Rep.Shared.MapExpansionPolicy)
local Rewards=require(script.Parent.Rewards)
local Evidence=require(script.Parent.AcceptedMovementEvidence)
local books={}
local last=0
Run.Heartbeat:Connect(function()
    local t=workspace:GetServerTimeNow()
    if t-last<.25 then return end
    last=t
    for _,player in ipairs(Players:GetPlayers()) do
        local ready=Rewards.earned(player,S.source(1))~=nil
        if not ready then continue end
        local s=books[player]
        if not s then
            s=S.new()
            for i in ipairs(S.List) do if Rewards.earned(player,S.source(i))>0 then S.take(s,i) end end
            books[player]=s
            player:SetAttribute("Secrets",S.pack(s))
        end
        local at=if player:GetAttribute("SecretObbyActive")==true then nil else Evidence.read(player)
        if at and at.supported and at.supportKind=="deck" and at.characterIdentity==player.Character and M.onWalkable(at.zone,at.x,at.z) then
            local i=S.at(s,at.zone,at.x,at.z)
            if i and (Rewards.earned(player,S.source(i))>0 or Rewards.discover(player,S.source(i),"a hidden bottle")) then
                S.take(s,i)
                player:SetAttribute("Secrets",S.pack(s))
            end
        end
        for _,set in ipairs(S.sets(s)) do
            if Rewards.earned(player,set.source)==0 then Rewards.discover(player,set.source,set.why) end
        end
    end
end)
Players.PlayerRemoving:Connect(function(player) books[player]=nil end)
