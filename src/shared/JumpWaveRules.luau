-- Ordered giant-wave sweep eligibility (no rewards, no remotes).
-- Input samples are accepted server motion, never a client hit report.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local M=if scriptRef then require(scriptRef.Parent.MapExpansionPolicy) else require("./MapExpansionPolicy")
local J=if scriptRef then require(scriptRef.Parent.JumpProgressionPolicy) else require("./JumpProgressionPolicy")
local W={}
local DECK=M.Floor
local function finite(n)
    return type(n)=="number" and n==n and math.abs(n)<1e13
end
local function validSample(s)
    return type(s)=="table" and finite(s.x) and finite(s.z) and finite(s.feetY) and finite(s.t)
end
function W.new(zone,flightId)
    assert(M.Zones[zone] and type(flightId)=="string" and #flightId>0 and #flightId<=100)
    return {zone=zone,flightId=flightId,tracks={},complete={}}
end
local function sideOf(u,half)
    if u < -half then return -1 elseif u > half then return 1 else return 0 end
end
local function coordinates(zone,r,s,front)
    local dx,dz=s.x-zone.x,s.z-zone.z
    return dx*r.dx+dz*r.dz-front,-dx*r.dz+dz*r.dx
end
function W.observe(tracker,previous,current,power)
    assert(type(tracker)=="table" and M.Zones[tracker.zone],"unknown wave zone")
    if tracker.closed then return {},false end
    if not (validSample(previous) and validSample(current) and current.t>previous.t and current.t-previous.t<=.25) then
        return {},false
    end
    if not finite(power) or power<58 or power>J.MaxPower then return {},false end
    local zone=M.Zones[tracker.zone]
    local contacts={}
    for lane,r in ipairs(zone.routes) do
        local a,b=M.waveAt(tracker.zone,lane,previous.t),M.waveAt(tracker.zone,lane,current.t)
        -- Phase-spawn/expiry ambiguity cannot produce a clearance receipt.
        if not a or not b or a.cycle~=b.cycle or a.id~=b.id then continue end
        local u0,v0=coordinates(zone,r,previous,a.front)
        local u1,v1=coordinates(zone,r,current,b.front)
        local half=M.WaveBand/2
        local span=r.span/2
        local longitudinal=math.min(u0,u1)<=half and math.max(u0,u1)>=-half
        local lateralOverlap=math.min(v0,v1)<=span and math.max(v0,v1)>=-span
        if not longitudinal or not lateralOverlap then continue end
        local reliableSide=math.abs(v0)<=span and math.abs(v1)<=span
        local clearance=J.observedClear(a.id,DECK,previous.feetY,current.feetY)
            and J.apex(power)>=J.Waves[a.id].clearance+J.ClearanceMargin
        local key=tracker.zone..":"..lane..":"..a.cycle
        local track=tracker.tracks[key]
        local startSide,endSide=sideOf(u0,half),sideOf(u1,half)
        if not track then
            track={entry=startSide,valid=startSide~=0,done=false}
            tracker.tracks[key]=track
        end
        if not reliableSide or not clearance then
            track.valid=false
            tracker.complete[key]=nil
        end
        if not track.done and endSide~=0 then
            -- Full crossing means opposite edge, not touching or retreat.
            if track.entry~=0 and endSide==-track.entry and track.valid then
                tracker.complete[key]=table.freeze({
                    id="jump:"..tracker.flightId..":"..key,zone=tracker.zone,lane=lane,
                    cycle=a.cycle,wave=a.id,flightId=tracker.flightId,
                })
            end
            track.done=true
        end
        table.insert(contacts,{zone=tracker.zone,lane=lane,cycle=a.cycle,wave=a.id,
            heightClear=clearance,observedClear=clearance and reliableSide,fullCrossing=tracker.complete[key]~=nil})
    end
    return contacts,true
end
function W.landed(tracker,validDeckLanding)
    if not tracker or tracker.closed then return {} end
    tracker.closed=true
    if validDeckLanding~=true then return {} end
    local result={}
    for _,receipt in pairs(tracker.complete) do table.insert(result,receipt) end
    table.sort(result,function(a,b) return a.lane<b.lane or (a.lane==b.lane and a.cycle<b.cycle) end)
    return result
end
return table.freeze(W)
