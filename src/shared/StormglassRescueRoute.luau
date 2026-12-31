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
-- Later rescue districts use the exact same capture/release authority as
-- Stormglass. New site IDs are appended after old starter/outer/Storm sites,
-- so old Citadel marks and named route awards remain unchanged.
local all=table.clone(S.All)
all.Spots=table.clone(S.All.Spots)
local extras={}
local function makeRoute(id,distances)
    local loc=M.Zones[id]
    local route={Zone=id,Spots={},StartId=#all.Spots,Bank=18,All=all}
    for lane,direction in ipairs(loc.routes) do
        for j,d in ipairs(distances) do
            local side=(j-2)*13
            local site=table.freeze({lane=lane,kind=(lane*3+j+(if id=="aurora" then 3 else 1))%#C.Birds+1,
                x=loc.x+direction.dx*d-direction.dz*side,z=loc.z+direction.dz*d+direction.dx*side})
            assert(M.onWalkable(id,site.x,site.z),"Later district pickup outside physical route")
            table.insert(route.Spots,site)
            table.insert(all.Spots,site)
        end
    end
    table.freeze(route.Spots)
    function route.home(x,z)
        return (x-loc.x)^2+(z-loc.z)^2<=route.Bank^2
    end
    function route.markBits(p)
        local marked=p.laterBanked and p.laterBanked[id]
        local bits={}
        for i=1,#route.Spots do bits[i]=if marked and marked[i] then "1" else "0" end
        return table.concat(bits)
    end
    function route.markCount(p)
        local marked=p.laterBanked and p.laterBanked[id]
        local count=0
        for i=1,#route.Spots do if marked and marked[i] then count+=1 end end
        return count
    end
    function route.step(p,crew,t,x,z,supported)
        if not supported or not M.onWalkable(id,x,z) then return end
        if route.home(x,z) then
            if #p.flock==0 then return end
            local worth=R.worth(p,all)
            p.laterBanked=p.laterBanked or {}
            local marked=p.laterBanked[id] or {}
            p.laterBanked[id]=marked
            for _,siteId in ipairs(p.flock) do
                local index=siteId-route.StartId
                if route.Spots[index] then marked[index]=true end
            end
            local n=R.release(p,all,t,true)
            p.trip={n=n,gold=0,lanes={}}
            local score=worth*(if t<crew.untilTime then 2 else 1)
            p.points+=score
            crew.count+=n
            if crew.count>=C.Goal then crew.count-=C.Goal;crew.untilTime=t+C.Boost end
            return "Home",n,score
        end
        local capacity=if R.capacity then R.capacity(p,C) else C.Limit
        if #p.flock>=capacity then return end
        for i,site in ipairs(route.Spots) do
            if (site.x-x)^2+(site.z-z)^2<=C.Radius^2 then
                local kind=R.capture(p,all,crew,route.StartId+i)
                if kind then return "Found",kind,false end
            end
        end
    end
    extras[id]=table.freeze(route)
end
makeRoute("embervault",{125,185,235})
makeRoute("aurora",{135,205,250})
table.freeze(all.Spots);table.freeze(all)
S.AllMaps=all
S.Extras=table.freeze(extras)
return table.freeze(S)
