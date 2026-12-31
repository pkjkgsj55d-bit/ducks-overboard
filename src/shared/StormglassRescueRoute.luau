-- Stormglass Citadel rescue foundation. No grant or unlock authority.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local C=if scriptRef then require(scriptRef.Parent.Config) else require("./Config")
local M=if scriptRef then require(scriptRef.Parent.MapExpansionPolicy) else require("./MapExpansionPolicy")
local R=if scriptRef then require(scriptRef.Parent.Rescue) else require("./Rescue")
local O=if scriptRef then require(scriptRef.Parent.OuterRescueRoute) else require("./OuterRescueRoute")
local S={}
local zone=M.Zones.stormglass
S.Zone="stormglass"
S.StartId=#O.All.Spots
S.Bank=18
S.Spots={}
S.All=table.clone(O.All)
S.All.Spots=table.clone(O.All.Spots)
-- Three distinctive island rescue clusters beyond the large citadel hub.
-- Lane IDs are local to Stormglass, never used for starter named-pier orders.
for lane,route in ipairs(zone.routes) do
    for j,d in ipairs({120,170,210}) do
        local side=(j-2)*12
        local spot=table.freeze({lane=lane,kind=(lane*3+j)%#C.Birds+1,
            x=zone.x+route.dx*d-route.dz*side,z=zone.z+route.dz*d+route.dx*side})
        assert(M.onWalkable(S.Zone,spot.x,spot.z),"Stormglass pickup outside physical route")
        table.insert(S.Spots,spot)
        table.insert(S.All.Spots,spot)
    end
end
table.freeze(S.Spots);table.freeze(S.All.Spots);table.freeze(S.All)
-- One expedition per joined player session. Only banked physical site IDs
-- earn signal marks; refills, loss, pet bonuses and replicated attrs do not.
S.FinaleXP=75
function S.beaconBits(p)
    local bits={}
    for i=1,#S.Spots do bits[i]=if p.stormBanked and p.stormBanked[i] then "1" else "0" end
    return table.concat(bits)
end
function S.beaconCount(mark)
    local n=0
    for i=1,#S.Spots do if string.sub(mark,i,i)=="1" then n+=1 end end
    return n
end
function S.beaconRoute(mark,lane)
    return string.sub(mark,(lane-1)*3+1,lane*3)=="111"
end
function S.home(x,z)
    return (x-zone.x)^2+(z-zone.z)^2<=S.Bank^2
end
function S.step(p,crew,t,x,z,supported)
    if not supported or not M.onWalkable(S.Zone,x,z) then return end
    if S.home(x,z) then
        if #p.flock==0 then return end
        -- Normal physical bank only. No named starter route, gold, fake
        -- giant-wave bonus, paid luck or independent currency multiplier.
        local worth=R.worth(p,S.All)
        local marked=p.stormBanked or {}
        p.stormBanked=marked
        for _,id in ipairs(p.flock) do
            local index=id-S.StartId
            if S.Spots[index] then marked[index]=true end
        end
        local n=R.release(p,S.All,t,true)
        local finale=not p.stormComplete and S.beaconCount(S.beaconBits(p))==#S.Spots
        if finale then
            p.stormComplete=true
            p.points+=S.FinaleXP
        end
        p.trip={n=n,gold=0,lanes={}}
        local score=worth*(if t<crew.untilTime then 2 else 1)
        p.points+=score
        crew.count+=n
        if crew.count>=C.Goal then
            crew.count-=C.Goal
            crew.untilTime=t+C.Boost
        end
        return "Home",n,score,finale
    end
    if #p.flock>=C.Limit then return end
    for i,s in ipairs(S.Spots) do
        if (s.x-x)^2+(s.z-z)^2<=C.Radius^2 then
            local kind=R.capture(p,S.All,crew,S.StartId+i)
            if kind then return "Found",kind,false end
        end
    end
    return nil
end
return table.freeze(S)
