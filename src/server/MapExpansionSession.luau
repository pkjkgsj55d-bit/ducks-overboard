-- Server-only zone tenancy and transit coordinator. No remote is exposed.
-- Binding is deliberately absent until Dock owner implements per-zone movement,
-- accepted-position proof and reset hooks in its authoritative roster.
local Rep=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local T=require(Rep.Shared.MapTransitRules)
local M=require(Rep.Shared.MapExpansionPolicy)
local S={}
local sessions={}
local binding=nil
local visits={}
-- Optional best-effort streaming work is never a transit authority input.
local streamInFlight={}
local StreamTimeout=.20 -- positive and shorter than the unchanged .25s lead
local travelAuthorizer=nil
local required={"ready","inspect","acceptPosition","prepare","commit","recover"}
local function now() return os.clock() end
local function call(fn,...)
    local ok,result=pcall(fn,...)
    if ok then return result end
    warn("[Ducks] Map transit callback unavailable")
    return nil
end
local function mirror(pl,s)
    if pl.Parent then
        pl:SetAttribute("MapZone",s.zone)
        pl:SetAttribute("MapTransitActive",s.phase=="transit")
        pl:SetAttribute("MapTransitGeneration",s.generation)
    end
end
local function set(pl,s)
    sessions[pl]=s
    mirror(pl,s)
end
local function visited(pl)
    local v=visits[pl]
    if not v then v={starter=true};visits[pl]=v end
    return v
end
local function transition(pl,generation,phase,zone)
    if pl.Parent then pl:SetAttribute("PortalTransition",tostring(generation).."|"..phase.."|"..zone) end
end
function S.bindFastTravelAuthorizer(fn)
    assert(travelAuthorizer==nil and type(fn)=="function","fast travel authority binds once")
    travelAuthorizer=fn
end
function S.travelDestinations(pl)
    local s=S.ensure(pl)
    local v=visited(pl)
    local out={}
    for _,id in ipairs({"starter","outer","stormglass","embervault","aurora"}) do
        local name=if id=="starter" then "Starter Harbor" else M.Zones[id].title
        local unlocked=v[id]==true
        local current=s.zone==id
        table.insert(out,table.freeze({id=id,name=name,unlocked=unlocked,current=current,
            reason=if current then "ALREADY_HERE" elseif not unlocked then "VISIT_BY_PORTAL" else "OK"}))
    end
    return table.freeze(out)
end
function S.bind(callbacks)
    assert(binding==nil,"map authority already bound")
    assert(type(callbacks)=="table","map authority callback contract missing")
    for _,key in ipairs(required) do assert(type(callbacks[key])=="function","map authority callback missing: "..key) end
    binding=table.freeze(table.clone(callbacks))
end
function S.ready()
    return binding~=nil and call(binding.ready)==true
end
function S.ensure(pl)
    local s=sessions[pl]
    if not s then s=T.new(); set(pl,s);visited(pl) end
    return s
end
function S.snapshot(pl) return S.ensure(pl) end
function S.zone(pl) return S.ensure(pl).zone end
-- Pending remains exclusive until commit/recovery, even after its deadline.
function S.isPending(pl)
    local s=sessions[pl]
    return s~=nil and s.phase=="transit"
end
function S.isTransitioning(pl)
    local s=sessions[pl]
    return s~=nil and T.inTransit(s,now())
end
-- Return/reset must revoke remote-zone tenancy even if readiness drops. The
-- Dock recover callback clears accepted movement/capture state, no payout.
-- moveTo is optional on normal respawn (the original SpawnLocation is there).
function S.reset(pl,reason,moveTo)
    local current=sessions[pl]
    if not current then return false end
    if current.zone=="starter" and current.phase=="idle" then
        set(pl,T.reset(current))
        return true
    end
    -- Revoke the old generation before any callback can yield.
    set(pl,T.reset(current))
    if current.phase=="transit" and current.pending.walkthrough then transition(pl,current.generation,"failed",current.pending.to) end
    local moved=true
    if moveTo then moved=call(moveTo,M.StarterArrival)==true end
    local recovered=binding~=nil and call(binding.recover,pl,reason)==true

    return moved and recovered
end
-- Called exclusively inside Dock after a verified accepted ground sample
-- and destination raycast. No public event, teleport or independent grant.
function S.walkAcross(pl,from,to,before,after)
    if not pl.Parent or not S.ready() then return false,"NOT_BOUND" end
    local current=S.ensure(pl)
    local evidence=call(binding.inspect,pl,from)
    if sessions[pl]~=current or not S.ready() then return false,"STALE_RECEIPT" end
    local nextState,ok,why=T.walkAcross(current,from,to,evidence,before,after)
    if not ok then return false,why end
    set(pl,nextState)
    visited(pl)[to]=true
    return true,"OK"
end
function S.leave(pl)
    sessions[pl]=nil
    visits[pl]=nil
    streamInFlight[pl]=nil
end
local function prefetch(pl,pending,receipt)
    -- No new remote or client destination. Only an already prepared receipt
    -- can launch this transient server request; no persistent replication focus.
    if workspace.StreamingEnabled~=true or streamInFlight[pl] then return end
    local character=pl.Character
    if not character or not character.Parent or not pl.Parent then return end
    local token={}
    streamInFlight[pl]=token
    local launched=pcall(task.spawn,function()
        -- The scheduled worker might start after a reset/expiry/departure.
        -- Its completion is never read by the movement or commit path.
        if streamInFlight[pl]==token and sessions[pl]==pending and pl.Parent
            and pl.Character==character and character.Parent
            and workspace.StreamingEnabled==true and T.inTransit(pending,now()) then
            local arrival=receipt.arrival
            pcall(function()
                pl:RequestStreamAroundAsync(Vector3.new(arrival.x,M.Floor,arrival.z),StreamTimeout)
            end)
        end
        -- At most one actual in-flight API call per player, even if an engine
        -- request returns late. Never clear a successor's token after leave.
        if streamInFlight[pl]==token then streamInFlight[pl]=nil end
    end)
    if not launched and streamInFlight[pl]==token then streamInFlight[pl]=nil end
end
-- Both actual portal and accessibility prompt use the same private receipt;
-- fast travel has an additional bound server-only entitlement check.
local function execute(pl,before,pending,receipt,moveTo,lead)
    set(pl,pending)
    if receipt.walkthrough then transition(pl,pending.generation,"loading",receipt.to) end
    local prepared=call(binding.prepare,pl,receipt)==true
    if sessions[pl]~=pending or not pl.Parent then return false,"STALE_RECEIPT" end
    if not prepared or not T.inTransit(pending,now()) or not S.ready() then
        S.reset(pl,"prepare_failed",moveTo)
        return false,"RECOVERY_REQUIRED"
    end
    -- Bounded lead lets the client display aperture loading before commit.
    -- This is NOT a render-completion proof; the client separately checks
    -- replicated zone/arrival/support plus actual streaming witness.
    if receipt.walkthrough and lead then
        prefetch(pl,pending,receipt)
        task.wait(T.PortalLeadSeconds)
    end
    if sessions[pl]~=pending or not pl.Parent then return false,"STALE_RECEIPT" end
    if not T.inTransit(pending,now()) or not S.ready() then
        S.reset(pl,"transit_timeout",moveTo)
        return false,"RECOVERY_REQUIRED"
    end
    local moved=call(moveTo,receipt.arrival)==true
    if sessions[pl]~=pending or not pl.Parent then return false,"STALE_RECEIPT" end
    if not moved or not T.inTransit(pending,now()) or not S.ready() then
        S.reset(pl,"move_failed",moveTo)
        return false,"RECOVERY_REQUIRED"
    end
    local committed=call(binding.commit,pl,receipt)==true
    if sessions[pl]~=pending or not pl.Parent then return false,"STALE_RECEIPT" end
    local nextState,ok=T.finish(pending,receipt.id,committed and S.ready(),now())
    if not ok then
        S.reset(pl,"commit_failed",moveTo)
        return false,"RECOVERY_REQUIRED"
    end
    set(pl,nextState)
    visited(pl)[receipt.to]=true
    if receipt.walkthrough then transition(pl,pending.generation,"arrived",receipt.to) end
    return true,"OK",receipt
end
local function inspect(pl,position)
    if not pl.Parent or not S.ready() then return nil,nil,"NOT_BOUND" end
    local before=S.ensure(pl)
    if before.phase~="idle" then return nil,nil,"BUSY" end
    local evidence=call(binding.inspect,pl,before.zone)
    if pl:GetAttribute("SecretObbyActive")==true then return nil,nil,"ACTIVE_ACTIVITY" end
    if call(binding.acceptPosition,pl,before.zone,position)~=true then return nil,nil,"MOTION_NOT_ACCEPTED" end
    if sessions[pl]~=before or not S.ready() then return nil,nil,"STALE_RECEIPT" end
    return before,evidence,"OK"
end
-- Server prompt adapter and accepted aperture consumer only; no exposed remote.
function S.tryTransit(pl,gateId,position,moveTo,lead)
    if type(moveTo)~="function" then return false,"NOT_BOUND" end
    local before,evidence,why=inspect(pl,position)
    if not before then return false,why end
    local id=tostring(before.generation)..":"..Http:GenerateGUID(false)
    local pending,receipt,reason=T.begin(before,gateId,{generation=before.generation,id=id},evidence,position,now(),true)
    if not receipt then return false,reason end
    return execute(pl,before,pending,receipt,moveTo,lead==true)
end
function S.fastTravel(pl,target,position,moveTo)
    if type(target)~="string" or type(moveTo)~="function" then return false,"TRAVEL_LOCKED" end
    local before,evidence,why=inspect(pl,position)
    if not before then return false,why end
    if not visited(pl)[target] then return false,"TRAVEL_LOCKED" end
    if target==before.zone then return false,"ALREADY_HERE" end
    if travelAuthorizer==nil or call(travelAuthorizer,pl)~=true then return false,"PASS_REQUIRED" end
    if sessions[pl]~=before or not pl.Parent or not S.ready() then return false,"STALE_RECEIPT" end
    -- Entitlement may yield. Require the original position to still match fresh
    -- accepted movement, actual support, the same character/session and private economy.
    local after,currentEvidence,currentWhy=inspect(pl,position)
    if after~=before then return false,currentWhy end
    evidence=currentEvidence
    local id=tostring(before.generation)..":"..Http:GenerateGUID(false)
    local pending,receipt,reason=T.beginTravel(before,target,{generation=before.generation,id=id},evidence,position,now(),true,true,visited(pl))
    if not receipt then return false,reason end
    return execute(pl,before,pending,receipt,moveTo,true)
end
return table.freeze(S)
