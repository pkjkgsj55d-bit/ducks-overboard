-- Local explanation only. Actual VerifiedTransit remains server-owned;
-- never disable a prompt, grant travel, or change any server evidence.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local Run=game:GetService("RunService")
local player=Players.LocalPlayer
local M=require(Rep.Shared.MapExpansionPolicy)
local Hint="Bank your ducks first"
local tracked={}
local stopped=false
local function restore(prompt,original)
    pcall(function()
        -- Do not overwrite a genuinely different server/UI label.
        if prompt.ActionText==Hint then prompt.ActionText=original end
    end)
end
local function refresh()
    if stopped then return end
    local flock=player:GetAttribute("Flock")
    local carrying=type(flock)=="string" and #flock>0
    local found={}
    local root=workspace:FindFirstChild("MapExpansionPreview")
    if root and root:IsA("Model") then
        -- Bounded exact direct-child scan (only the authored gate list).
        -- This handles streamed-out/in gates and an entirely recreated map.
        for _,g in ipairs(M.Gates) do
            local model=root:FindFirstChild(g.id)
            if model and model:IsA("Model") and model:GetAttribute("GateId")==g.id and model:GetAttribute("ZoneId")==g.from then
                local anchor=model:FindFirstChild("Server transit prompt anchor")
                local prompt=anchor and anchor:FindFirstChild("VerifiedTransit")
                if anchor and anchor:IsA("BasePart") and prompt and prompt:IsA("ProximityPrompt") then
                    found[prompt]=true
                    if not tracked[prompt] then
                        tracked[prompt]=if prompt.ActionText==Hint then (if g.walkthrough then "Travel (or walk through)" else "Travel") else prompt.ActionText
                    end
                    if carrying then
                        if prompt.ActionText~=Hint then prompt.ActionText=Hint end
                    else restore(prompt,tracked[prompt]) end
                end
            end
        end
    end
    for prompt,original in pairs(tracked) do
        if not found[prompt] then
            restore(prompt,original)
            tracked[prompt]=nil
        end
    end
end
local changed=player:GetAttributeChangedSignal("Flock"):Connect(refresh)
local elapsed=0
local heartbeat=Run.Heartbeat:Connect(function(dt)
    elapsed+=dt
    if elapsed>=.25 then elapsed%=.25;refresh() end
end)
script.Destroying:Connect(function()
    if stopped then return end
    stopped=true
    changed:Disconnect();heartbeat:Disconnect()
    for prompt,original in pairs(tracked) do restore(prompt,original) end
    table.clear(tracked)
end)
refresh()
