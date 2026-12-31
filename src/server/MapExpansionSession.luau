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
    if not s then s=T.new(); set(pl,s) end
    return s
end
function S.snapshot(pl) return S.ensure(pl) end
function S.zone(pl) return S.ensure(pl).zone end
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
    return true,"OK"
end
function S.leave(pl)
    sessions[pl]=nil
end
-- Called ONLY by the server prompt script with raycast-backed current body
-- evidence and a trusted movement closure. The Dock callback additionally
-- checks this against its accepted motion sample; it must never simply return
-- true from a client claim or a position attribute.
function S.tryTransit(pl,gateId,position,moveTo)
    if not pl.Parent or type(moveTo)~="function" or not S.ready() then return false,"NOT_BOUND" end
    local before=S.ensure(pl)
    if before.phase~="idle" then return false,"BUSY" end
    local evidence=call(binding.inspect,pl,before.zone)
    -- Defense in depth: the server-set obby mirror is not sole authority.
    if pl:GetAttribute("SecretObbyActive")==true then return false,"ACTIVE_ACTIVITY" end
    if call(binding.acceptPosition,pl,before.zone,position)~=true then return false,"MOTION_NOT_ACCEPTED" end
    if sessions[pl]~=before or not S.ready() then return false,"STALE_RECEIPT" end
    local id=tostring(before.generation)..":"..Http:GenerateGUID(false)
    local pending,receipt,why=T.begin(before,gateId,{generation=before.generation,id=id},evidence,position,now(),true)
    if not receipt then return false,why end
    set(pl,pending)
    -- Callbacks MUST be bounded and non-yielding. Check generation and deadline
    -- after every step anyway so a concurrent respawn/leave cannot commit it.
    local prepared=call(binding.prepare,pl,receipt)==true
    if sessions[pl]~=pending or not pl.Parent then return false,"STALE_RECEIPT" end
    if not prepared or not T.inTransit(pending,now()) or not S.ready() then
        S.reset(pl,"prepare_failed",moveTo)
        return false,"RECOVERY_REQUIRED"
    end
    local moved=call(moveTo,receipt.arrival)==true
    if sessions[pl]~=pending or not pl.Parent then return false,"STALE_RECEIPT" end
    if not moved or not T.inTransit(pending,now()) or not S.ready() then
        S.reset(pl,"move_failed",moveTo)
        return false,"RECOVERY_REQUIRED"
    end
    -- Commit updates the actual Dock zone/motion state using receipt.to,
    -- then this private session commits the same receipt exactly once.
    local committed=call(binding.commit,pl,receipt)==true
    if sessions[pl]~=pending or not pl.Parent then return false,"STALE_RECEIPT" end
    local nextState,ok=T.finish(pending,receipt.id,committed and S.ready(),now())
    if not ok then
        S.reset(pl,"commit_failed",moveTo)
        return false,"RECOVERY_REQUIRED"
    end
    set(pl,nextState)
    return true,"OK",receipt
end
return table.freeze(S)
