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
        local n=R.release(p,S.All,t,true)
        p.trip={n=n,gold=0,lanes={}}
        local score=worth*(if t<crew.untilTime then 2 else 1)
        p.points+=score
        crew.count+=n
        if crew.count>=C.Goal then
            crew.count-=C.Goal
            crew.untilTime=t+C.Boost
        end
        return "Home",n,score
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
