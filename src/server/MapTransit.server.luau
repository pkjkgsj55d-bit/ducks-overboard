-- Server-only accessibility prompts and accepted-motion aperture consumer.
local Players=game:GetService("Players")
local Rep=game:GetService("ReplicatedStorage")
local C=require(Rep.Shared.Config)
local M=require(Rep.Shared.MapExpansionPolicy)
local S=require(script.Parent.MapExpansionSession)
local T=require(Rep.Shared.MapTransitRules)
local hasEvidence,E=pcall(function() return require(script.Parent.AcceptedMovementEvidence) end)
local root=workspace:WaitForChild("MapExpansionPreview")
while root:GetAttribute("GeometryParts")==nil do task.wait(.1) end
local prompts={}
local reasons={
    NOT_BOUND="Map transit is not ready.",BUSY="Already travelling.",MOTION_NOT_ACCEPTED="Stand still on the gate platform.",
    AUTHORITY_NOT_READY="Map authority not ready.",BANK_FIRST="Bank your flock before travelling.",
    ACTIVE_ACTIVITY="Finish your current activity first.",TOO_FAR_OR_NOT_SUPPORTED="Stand on solid ground near the gate.",
    WRONG_ZONE="This gate is not in your current map.",PHYSICAL_RESCUES="Stormglass needs 400 physical rescues and every lighthouse repair.",
    LEVEL="Stormglass needs level 10.",JUMP_UPGRADE="Stormglass needs the earned/applied stage 4 jump upgrade.",
    ROUTE_PERMIT="Stormglass needs all 3 earned certificates and prestige 1.",INVALID_PROGRESS="Progress could not be verified.",
    RECOVERY_REQUIRED="Transit failed. Reset character if not back in starter harbor.",
    LATER_PHYSICAL="More physical rescues required for this portal.",LATER_LEVEL="Earn the required player level first.",
    LATER_SITES="Bank ducks from all nine sites in this district first.",
}
local function message(pl,text)
    if not pl.Parent then return end
    pl:SetAttribute("MapTransitMessage",text)
    pl:SetAttribute("MapTransitNotice",(pl:GetAttribute("MapTransitNotice") or 0)+1)
end
local function body(pl)
    local char=pl.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    local r=char and char:FindFirstChild("HumanoidRootPart")
    if not (hum and r and hum.Health>0 and not r.Anchored) then return nil,nil,nil end
    return char,hum,r
end
local function mover(pl,expectedCharacter)
    return function(arrival)
        local char,hum,r=body(pl)
        if not r or (expectedCharacter and char~=expectedCharacter) then return false end
        local offset=r.Position.Y-C.feet(r,hum)
        if not (offset==offset and offset>=1 and offset<=8) then return false end
        r.AssemblyLinearVelocity=Vector3.zero
        r.AssemblyAngularVelocity=Vector3.zero
        r.CFrame=CFrame.new(arrival.x,M.Floor+offset+.18,arrival.z)
        return true
    end
end
local function evidence(pl,gate)
    local char,hum,r=body(pl)
    if not r then return nil,nil end
    local zone=if gate.from=="starter" then workspace:FindFirstChild("Harbor") else root:FindFirstChild(gate.from)
    if not zone then return nil,nil end
    local p=r.Position
    local feet=C.feet(r,hum)
    local depth=math.max(.2,p.Y-feet+1.2)
    local cast=RaycastParams.new()
    cast.FilterType=Enum.RaycastFilterType.Include
    local linked=if gate.from=="starter" then root:FindFirstChild("StarterLink") else nil
    cast.FilterDescendantsInstances=if linked then {zone,linked} else {zone}
    local hit=workspace:Raycast(p,Vector3.new(0,-depth,0),cast)
    local supported=hit~=nil and hit.Instance.CanCollide==true and math.abs(hit.Position.Y-M.Floor)<=.12
    return {x=p.X,z=p.Z,feetY=feet,grounded=supported},char
end
for _,gate in ipairs(M.Gates) do
    local g=root:WaitForChild(gate.id)
    local anchor=Instance.new("Part")
    anchor.Name="Server transit prompt anchor"
    anchor.Size=Vector3.new(1,1,1)
    anchor.CFrame=CFrame.new(gate.x,8.5,gate.z)
    anchor.Anchored=true
    anchor.CanCollide,anchor.CanTouch,anchor.CanQuery,anchor.CastShadow=false,false,false,false
    anchor.Transparency=1
    anchor.Parent=g
    local prompt=Instance.new("ProximityPrompt")
    prompt.Name="VerifiedTransit"
    prompt.Enabled=false
    prompt.ActionText=if gate.walkthrough then "Travel (or walk through)" else "Travel"
    prompt.ObjectText=if gate.id=="main2_gate" then "400 rescues / 3 certificates" else gate.title
    prompt.MaxActivationDistance=12
    prompt.RequiresLineOfSight=false
    prompt.HoldDuration=.3
    prompt.KeyboardKeyCode=Enum.KeyCode.E
    prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
    prompt.Parent=anchor
    local status=nil
    for _,d in ipairs(g:GetDescendants()) do if d:IsA("TextLabel") and d.Name=="GateStatus" then status=d; break end end
    table.insert(prompts,{prompt=prompt,model=g,gate=gate,status=status})
    prompt.Triggered:Connect(function(pl)
        -- Even spoofed Triggered events provide no trust: live geometry, server
        -- accepted motion, session zone, readiness and progression all recheck.
        if not S.ready() then return end
        local p,char=evidence(pl,gate)
        if not p then message(pl,"Stand on the gate platform."); return end
        local ok,why=S.tryTransit(pl,gate.id,p,mover(pl,char),true)
        if ok then
            message(pl,if gate.to=="starter" then "Returned to starter harbor." else "Welcome to "..M.Zones[gate.to].title..".")
        else
            message(pl,if gate.requiresEarnedUnlock and (why=="LATER_PHYSICAL" or why=="LATER_LEVEL" or why=="LATER_SITES") then T.gateRequirement(gate) else reasons[why] or "Transit unavailable.")
        end
    end)
end
local function join(pl)
    S.ensure(pl)
    pl.CharacterAdded:Connect(function()
        -- Zone sessions are not persisted, and the only SpawnLocation remains
        -- in starter. A reset revokes remote-zone tenancy and movement history.
        S.reset(pl,"character_reset")
    end)
end
Players.PlayerAdded:Connect(join)
for _,pl in ipairs(Players:GetPlayers()) do join(pl) end
Players.PlayerRemoving:Connect(function(pl) S.leave(pl) end)
local previous,walking,lastNotice={},{},{}
Players.PlayerRemoving:Connect(function(pl) previous[pl]=nil;walking[pl]=nil;lastNotice[pl]=nil end)
local wasReady=nil
while script.Parent do
    local ready=S.ready()
    if ready~=wasReady then
        root:SetAttribute("PortalsWired",ready)
        for _,row in ipairs(prompts) do
            row.prompt.Enabled=ready
            row.model:SetAttribute("GateEnabled",ready)
            if row.status then
                row.status.Text=if ready then T.gateRequirement(row.gate) else "Transit temporarily unavailable"
            end
        end
        -- If a trusted binding loses readiness after any player entered, do
        -- not strand them behind disabled gates. Server-owned fallback reset,
        -- no payout; normal return has no progression requirement.
        if not ready then
            for _,pl in ipairs(Players:GetPlayers()) do
                if S.zone(pl)~="starter" or S.snapshot(pl).phase=="transit" then
                    local recovered=S.reset(pl,"authority_lost",mover(pl,nil))
                    message(pl,if recovered then "Map unavailable. Returned to starter harbor." else "Map unavailable. Reset character to return to starter harbor.")
                end
            end
        end
        wasReady=ready
    end
    -- Revoke timed-out receipts even if a trusted callback stalled.
    for _,pl in ipairs(Players:GetPlayers()) do
        if S.snapshot(pl).phase=="transit" and not S.isTransitioning(pl) then
            local recovered=S.reset(pl,"transit_timeout",mover(pl,nil))
            message(pl,if recovered then "Transit timed out. Returned to starter harbor." else "Transit timed out. Reset character to return to starter harbor.")
        end
    end
    -- Poll the immutable accepted sequence, never raw root motion or client
    -- Touched. Same sequence is ignored, continuity protects skipped frames.
    if hasEvidence and ready then
        for _,pl in ipairs(Players:GetPlayers()) do
            local sample=E.read(pl)
            local old=previous[pl]
            if not sample or walking[pl] or S.snapshot(pl).phase~="idle" then previous[pl]=nil
            elseif not old or sample.sequence~=old.sequence then
                previous[pl]=sample
                if old and E.continues(old,sample) then
                    for _,row in ipairs(prompts) do
                        local gate=row.gate
                        if T.crossesAperture(gate,old,sample) then
                            local p,char=evidence(pl,gate)
                            if p then
                                walking[pl]=true
                                previous[pl]=nil
                                task.spawn(function()
                                    local ok,why=S.tryTransit(pl,gate.id,p,mover(pl,char),true)
                                    walking[pl]=nil
                                    previous[pl]=nil
                                    if ok then message(pl,if gate.to=="starter" then "Returned to starter harbor." else "Welcome to "..M.Zones[gate.to].title..".")
                                    elseif os.clock()-(lastNotice[pl] or -10)>=1.5 then
                                        lastNotice[pl]=os.clock()
                                        message(pl,if gate.requiresEarnedUnlock and (why=="LATER_PHYSICAL" or why=="LATER_LEVEL" or why=="LATER_SITES") then T.gateRequirement(gate) else reasons[why] or "Transit unavailable.")
                                    end
                                end)
                            end
                            break
                        end
                    end
                end
            end
        end
    end
    task.wait(.05)
end
