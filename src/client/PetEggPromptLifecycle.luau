-- Bounded local shell/prompt binding. The server still owns hatch distance,
-- costs, rolls and all gameplay. Reconcile just the two catalog stations.
local Run=game:GetService("RunService")
local L={}
function L.bind(player,eggs,onInspect)
    local records={}
    local stopped=false
    local function releasePlaque(record)
        local p=record.plaque
        if not p then return end
        pcall(function()
            p:SetAttribute("LocalPromptShown",false)
            p:SetAttribute("LocalPromptBaselineEnabled",nil)
            -- The hatch renderer owns its own label until its cancel/finish.
            -- A late label we alone suppressed must regain its authored state.
            if record.owned and p:GetAttribute("LocalHatching")~=true then p.Enabled=record.baseline end
        end)
        record.plaque=nil;record.owned=false
    end
    local function syncPlaque(record,hatching)
        local p=record.shell:FindFirstChild("Egg plaque")
        if p and not p:IsA("BillboardGui") then p=nil end
        if p~=record.plaque then
            releasePlaque(record)
            record.plaque=p
            if p then
                local hatchBaseline=p:GetAttribute("LocalHatchBaselineEnabled")
                record.baseline=if type(hatchBaseline)=="boolean" then hatchBaseline else p.Enabled
            end
        end
        if not p then return end
        local suppress=record.shown or hatching or p:GetAttribute("LocalHatching")==true
        if suppress then
            if not record.owned then
                local hatchBaseline=p:GetAttribute("LocalHatchBaselineEnabled")
                record.baseline=if type(hatchBaseline)=="boolean" then hatchBaseline else p.Enabled
            end
            record.owned=true
            if p.Enabled then p.Enabled=false end
        elseif record.owned then
            p.Enabled=record.baseline
            record.owned=false
        else
            -- Never turn on a disabled authored/external plaque.
            record.baseline=p.Enabled
        end
        p:SetAttribute("LocalPromptShown",record.shown)
        p:SetAttribute("LocalPromptBaselineEnabled",record.baseline)
    end
    local function live(record)
        return not stopped and workspace:FindFirstChild("PetEggs")==record.holder
            and record.holder.Parent==workspace and record.shell.Parent==record.holder
            and record.holder:FindFirstChild(record.egg.name)==record.shell
            and record.prompt.Parent==record.shell
    end
    local function release(record)
        for _,c in ipairs(record.connections) do c:Disconnect() end
        releasePlaque(record)
        pcall(function() record.prompt:Destroy() end)
    end
    local function sync(record)
        if not live(record) then return end
        local label=record.shell:FindFirstChild("Egg plaque")
        local saved=player:GetAttribute("Saved")
        local unlocked=(type(saved)=="number" and saved>0) or player:GetAttribute("HasPet")==true
        local hatching=player:GetAttribute("LocalEggHatchStation")==record.egg.name
            or record.shell:GetAttribute("LocalEggHatching")==true
            or (label and label:IsA("BillboardGui") and label:GetAttribute("LocalHatching")==true)
        local enabled=unlocked and not hatching
        if not enabled then record.shown=false end
        if record.prompt.Enabled~=enabled then record.prompt.Enabled=enabled end
        syncPlaque(record,hatching)
    end
    local function attach(holder,shell,egg,index)
        -- Only this exact client-owned prompt name is ours; do not remove server prompts.
        for _,old in ipairs(shell:GetChildren()) do
            if old:IsA("ProximityPrompt") and old.Name=="InspectEggClient" then old:Destroy() end
        end
        local prompt=Instance.new("ProximityPrompt")
        prompt.Enabled,prompt.Name=false,"InspectEggClient"
        prompt.ActionText,prompt.ObjectText="Inspect odds",egg.name.."  /  "..egg.cost.." tokens"
        prompt.MaxActivationDistance,prompt.RequiresLineOfSight,prompt.HoldDuration=15,false,0
        prompt.KeyboardKeyCode,prompt.GamepadKeyCode=Enum.KeyCode.E,Enum.KeyCode.ButtonR3
        prompt.Parent=shell
        local rec={holder=holder,shell=shell,egg=egg,prompt=prompt,shown=false,connections={}}
        table.insert(rec.connections,prompt.PromptShown:Connect(function()
            if live(rec) then
                sync(rec)
                if prompt.Enabled then rec.shown=true;sync(rec) end
            end
        end))
        table.insert(rec.connections,prompt.PromptHidden:Connect(function()
            if live(rec) then rec.shown=false;sync(rec) end
        end))
        table.insert(rec.connections,prompt.Triggered:Connect(function()
            if live(rec) then sync(rec);if prompt.Enabled then onInspect(index) end end
        end))
        sync(rec)
        return rec
    end
    local function reconcile()
        if stopped then return end
        local holder=workspace:FindFirstChild("PetEggs")
        for i,egg in ipairs(eggs) do
            local shell=holder and holder:FindFirstChild(egg.name)
            if shell and not shell:IsA("BasePart") then shell=nil end
            local record=records[i]
            if record and (record.shell~=shell or not live(record)) then release(record);records[i]=nil;record=nil end
            if shell and not record then records[i]=attach(holder,shell,egg,i)
            elseif record then sync(record) end
        end
    end
    local connections={
        player:GetAttributeChangedSignal("Saved"):Connect(reconcile),
        player:GetAttributeChangedSignal("HasPet"):Connect(reconcile),
        player:GetAttributeChangedSignal("LocalEggHatchStation"):Connect(reconcile),
    }
    local elapsed=0
    table.insert(connections,Run.Heartbeat:Connect(function(dt)
        elapsed+=dt
        if elapsed>=.2 then elapsed%=.2;reconcile() end
    end))
    reconcile()
    return function()
        if stopped then return end
        stopped=true
        for _,c in ipairs(connections) do c:Disconnect() end
        for i,rec in pairs(records) do release(rec);records[i]=nil end
    end
end
return table.freeze(L)