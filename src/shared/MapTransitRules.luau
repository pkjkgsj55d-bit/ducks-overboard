-- Server transit rules, pure and explicitly separate from decorative map data.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local M=if scriptRef then require(scriptRef.Parent.MapExpansionPolicy) else require("./MapExpansionPolicy")
local Mission=if scriptRef then require(scriptRef.Parent.Mission) else require("./Mission")
local Jump=if scriptRef then require(scriptRef.Parent.JumpProgressionPolicy) else require("./JumpProgressionPolicy")
local Expedition=if scriptRef then require(scriptRef.Parent.ExpeditionEconomy) else require("./ExpeditionEconomy")
local T={}
T.MaxGateDistance=12
T.TransitSeconds=1
T.Main2Requirement=table.freeze({physical=400,level=10,lighthouseStage=5,jumpStage=4,permit="tempest_permit",prestige=1})
local gates={}
for _,g in ipairs(M.Gates) do gates[g.id]=g end
local function finite(n)
    return type(n)=="number" and n==n and math.abs(n)<1e13
end
local function whole(n,lo,hi)
    return finite(n) and n%1==0 and n>=lo and n<=hi
end
local function state(zone,generation,phase,pending)
    return table.freeze({zone=zone,generation=generation,phase=phase,pending=pending})
end
function T.new()
    return state("starter",0,"idle",nil)
end
function T.gate(id)
    return gates[id]
end
function T.main2Eligible(e)
    local r=T.Main2Requirement
    if type(e)~="table" or not whole(e.physical,0,1e9) or not whole(e.xp,0,1e9)
        or not whole(e.unlockedJumpStage,1,#Jump.Stage) or not whole(e.appliedJumpStage,1,#Jump.Stage) then return false,"INVALID_PROGRESS" end
    if e.physical<r.physical or Mission.stage(e.physical)<r.lighthouseStage then return false,"PHYSICAL_RESCUES" end
    local level=Mission.level(e.xp)
    if level<r.level then return false,"LEVEL" end
    -- Upgrades are earned and persistent; spendable wallet debits must not revoke them.
    if e.unlockedJumpStage<r.jumpStage or e.appliedJumpStage<r.jumpStage or e.appliedJumpStage>e.unlockedJumpStage
        or level<Jump.Stage[e.unlockedJumpStage].level then
        return false,"JUMP_UPGRADE"
    end
    if type(e.expedition)~="table" then return false,"ROUTE_PERMIT" end
    local ok,profile=pcall(Expedition.read,e.expedition)
    if not ok or profile.baselinePhysical>e.physical or profile.prestige<r.prestige
        or profile.owned[r.permit]~=true then return false,"ROUTE_PERMIT" end
    return true,"OK"
end
function T.positionAtGate(g,p)
    if not g or type(p)~="table" or p.grounded~=true or not(finite(p.x) and finite(p.z) and finite(p.feetY)) then return false end
    if p.feetY<5.55 or p.feetY>7.25 or not M.onWalkable(g.from,p.x,p.z) then return false end
    return (p.x-g.x)^2+(p.z-g.z)^2<=T.MaxGateDistance^2+1e-6
end
-- The server generates generation-scoped GUID receipt IDs. Requests cannot
-- reuse a prior generation even after many legitimate back-and-forth trips.
local function receiptMatches(id,generation)
    return type(id)=="string" and #id<=110 and id:match("^"..tostring(generation)..":[%w%-_]+$")~=nil
end
function T.begin(s,gateId,request,evidence,position,now,bound)
    if bound~=true then return s,nil,"NOT_BOUND" end
    if s.phase~="idle" then return s,nil,"BUSY" end
    if type(request)~="table" or request.generation~=s.generation or not receiptMatches(request.id,s.generation)
        or not finite(now) then return s,nil,"STALE_RECEIPT" end
    local g=gates[gateId]
    if not g or g.from~=s.zone then return s,nil,"WRONG_ZONE" end
    if type(evidence)~="table" or evidence.ready~=true or evidence.movementReady~=true or evidence.zone~=s.zone then
        return s,nil,"AUTHORITY_NOT_READY"
    end
    if evidence.emptyFlock~=true then return s,nil,"BANK_FIRST" end
    if evidence.activeObby~=false or evidence.skillIdle~=true then return s,nil,"ACTIVE_ACTIVITY" end
    if not T.positionAtGate(g,position) then return s,nil,"TOO_FAR_OR_NOT_SUPPORTED" end
    if g.requiresEarnedUnlock then
        local eligible,why=T.main2Eligible(evidence)
        if not eligible then return s,nil,why end
    end
    local arrival=M.arrival(g.to)
    assert(arrival and M.onWalkable(g.to,arrival.x,arrival.z))
    local p=table.freeze({id=request.id,gateId=g.id,from=g.from,to=g.to,arrival=arrival,started=now,deadline=now+T.TransitSeconds})
    return state(s.zone,s.generation+1,"transit",p),p,"OK"
end
function T.finish(s,id,success,now)
    if s.phase~="transit" or not s.pending or s.pending.id~=id then return s,false,"STALE_RECEIPT" end
    if success~=true or not finite(now) or now<s.pending.started or now>s.pending.deadline then
        return state(s.zone,s.generation,"idle",nil),false,"ABORTED"
    end
    return state(s.pending.to,s.generation,"idle",nil),true,"OK"
end
-- Separate private walking transition, no teleport receipt or prompt.
-- The Dock has already proved a real support raycast for both samples.
-- This layer independently checks topology, freshness and player evidence.
function T.walkAcross(s,from,to,evidence,before,after)
    if s.phase~="idle" or s.zone~=from then return s,false,"BUSY" end
    if not ((from=="starter" and to=="outer") or (from=="outer" and to=="starter")) then
        return s,false,"WRONG_ZONE"
    end
    if type(evidence)~="table" or evidence.ready~=true or evidence.movementReady~=true
        or evidence.zone~=from then return s,false,"AUTHORITY_NOT_READY" end
    if evidence.emptyFlock~=true then return s,false,"BANK_FIRST" end
    if evidence.activeObby~=false or evidence.skillIdle~=true then return s,false,"ACTIVE_ACTIVITY" end
    if type(before)~="table" or type(after)~="table" or before.grounded~=true or after.grounded~=true
        or not finite(before.x) or not finite(before.z) or not finite(before.feetY) or not finite(before.t)
        or not finite(after.x) or not finite(after.z) or not finite(after.feetY) or not finite(after.t)
        or before.feetY<5.55 or before.feetY>6.65 or after.feetY<5.55 or after.feetY>6.65
        or after.t<=before.t or after.t-before.t>.16 or math.abs(after.feetY-before.feetY)>.65
        or M.linkSide(before.x,before.z)~=from or M.linkSide(after.x,after.z)~=to
        or not M.onLink(from,before.x,before.z) or not M.onLink(to,after.x,after.z)
        or (after.x-before.x)^2+(after.z-before.z)^2>25 then
        return s,false,"MOTION_NOT_ACCEPTED"
    end
    return state(to,s.generation+1,"idle",nil),true,"OK"
end
function T.reset(s)
    return state("starter",s.generation+1,"idle",nil)
end
function T.inTransit(s,now)
    return s.phase=="transit" and finite(now) and now>=s.pending.started and now<=s.pending.deadline
end
-- A coarse envelope, NOT an anti-cheat pass. Caller must still validate each
-- supported foot, movement budget, actual jump entitlement, hazards and water.
function T.expandedEnvelope(zone,x,feetY,z)
    local p=M.Zones[zone]
    if not p or not(finite(x) and finite(feetY) and finite(z)) then return false end
    return x>=p.sea.minX and x<=p.sea.maxX and z>=p.sea.minZ and z<=p.sea.maxZ and feetY>=-2 and feetY<=78
end
return table.freeze(T)
