-- Server-only immutable post-authority motion snapshots. Dock is the sole writer.
-- No reward, movement or client-visible remote; reader gets no mutable roster.
local E={}
local MaxAge=.16
local slots={}
local validator=nil
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<1e13 end
local function current(pl)
    if not validator then return nil end
    local ok,status=pcall(validator,pl)
    if not ok then return nil end
    return status
end
local function same(m,s)
    return type(s)=="table" and m.characterIdentity==s.characterIdentity and m.zone==s.zone
end
local function fresh(m,t)
    return finite(m.serverTime) and finite(t) and t>=m.serverTime and t-m.serverTime<=MaxAge
end
local function slot(pl)
    local s=slots[pl]
    if not s then s={sequence=0,generation=1};slots[pl]=s end
    return s
end
local function invalidate(pl)
    local s=slots[pl]
    if s and s.latest then
        s.latest=nil
        s.generation+=1
    end
end
local function publish(pl,m)
    local status=current(pl)
    if not status or type(m)~="table" or m.characterIdentity~=status.characterIdentity or m.zone~=status.zone
        or not fresh(m,workspace:GetServerTimeNow()) or not(finite(m.x) and finite(m.z) and finite(m.feetY))
        or type(m.supported)~="boolean" or (m.supported and m.supportKind~="deck" and m.supportKind~="water")
        or (not m.supported and m.supportKind~="air") then
        invalidate(pl)
        return false
    end
    local s=slot(pl)
    local old=s.latest
    if old then
        if m.serverTime<=old.serverTime then invalidate(pl);return false end
        -- Even skipped air/water samples break a continuous dry-deck run.
        if not same(m,old) or m.supportKind~=old.supportKind or m.supported~=old.supported
            or m.serverTime-old.serverTime>MaxAge then
            s.generation+=1
        end
    end
    s.sequence+=1
    s.latest=table.freeze({characterIdentity=m.characterIdentity,zone=m.zone,serverTime=m.serverTime,
        sequence=s.sequence,generation=s.generation,x=m.x,z=m.z,feetY=m.feetY,
        supported=m.supported,supportKind=m.supportKind})
    return true
end
function E.bind(validate)
    assert(validator==nil and type(validate)=="function","accepted movement writer may bind only once")
    validator=validate
    return table.freeze({publish=publish,invalidate=invalidate,leave=function(pl) slots[pl]=nil end})
end
function E.read(pl)
    local s=slots[pl]
    local m=s and s.latest
    if not m then return nil end
    local status=current(pl)
    if not same(m,status) or not fresh(m,workspace:GetServerTimeNow()) then invalidate(pl);return nil end
    return m
end
-- Reader helper: polling at 15Hz may legitimately skip 30Hz accepted samples.
-- No sequence adjacency requirement; generation, strictly increasing time/
-- sequence and <=.16s interval prevent a stale or interrupted run bridging.
-- Consumers must ALSO require the right zone, deck support, actual route/
-- checkpoint evidence and their own speed/time limits. This is not a receipt.
function E.continues(previous,currentSample)
    if type(previous)~="table" or type(currentSample)~="table" then return false end
    return same(previous,currentSample) and previous.generation==currentSample.generation
        and finite(previous.sequence) and finite(currentSample.sequence) and currentSample.sequence>previous.sequence
        and finite(previous.serverTime) and finite(currentSample.serverTime) and currentSample.serverTime>previous.serverTime
        and currentSample.serverTime-previous.serverTime<=MaxAge
        and previous.supported==currentSample.supported and previous.supportKind==currentSample.supportKind
end
return table.freeze(E)
