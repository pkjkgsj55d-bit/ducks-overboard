-- Outer Harbor rescue routes: three calm lanes, one southern challenge. Private capture/bank still owned by Dock.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local C=if scriptRef then require(scriptRef.Parent.Config) else require("./Config")
local M=if scriptRef then require(scriptRef.Parent.MapExpansionPolicy) else require("./MapExpansionPolicy")
local R=if scriptRef then require(scriptRef.Parent.Rescue) else require("./Rescue")
local O={}
O.StartId=#C.Spots
O.Bank=18
O.Spots={}
O.All=table.clone(C)
O.All.Spots=table.clone(C.Spots)
-- 3 per connected island, centerline and paths reachable from the ferry hub.
-- No pickups in water, no paid reward or luck bonus intrinsic to this route.
local z0=M.Zones.outer.z
for lane,dir in ipairs(C.Lanes) do
    for j,d in ipairs({105,145,190}) do
        local side=(j-2)*9
        local spot=table.freeze({lane=lane,kind=(lane*2+j-2)%#C.Birds+1,
            x=dir.x*d-dir.z*side,z=z0+dir.z*d+dir.x*side})
        assert(M.onWalkable("outer",spot.x,spot.z))
        table.insert(O.Spots,spot)
        table.insert(O.All.Spots,spot)
    end
end
-- The southern challenge offers a full six-bird flock on one island.
-- These additional ducks exist physically and must be carried/banked.
for j,spec in ipairs({{18,120},{-18,170},{12,220}}) do
    local spot=table.freeze({lane=3,kind=(j+4)%#C.Birds+1,x=spec[1],z=z0+spec[2]})
    assert(M.onWalkable("outer",spot.x,spot.z))
    table.insert(O.Spots,spot);table.insert(O.All.Spots,spot)
end
-- Additional dry island-side pickups away from the original central rescue
-- paths. Append only: first 15 route indices and all existing site positions
-- remain stable, including the southern challenge's original six.
for lane,dir in ipairs(C.Lanes) do
    for j,spec in ipairs({{130,-25},{130,25},{200,-25},{200,25}}) do
        local spot=table.freeze({lane=lane,kind=(lane+j-2)%#C.Birds+1,
            x=dir.x*spec[1]-dir.z*spec[2],z=z0+dir.z*spec[1]+dir.x*spec[2]})
        assert(M.onWalkable("outer",spot.x,spot.z))
        table.insert(O.Spots,spot);table.insert(O.All.Spots,spot)
    end
end
local L=if scriptRef then require(scriptRef.Parent.RescueCellLayout) else require("./RescueCellLayout")
O.LegacySpotCount=#O.Spots
for cellIndex,cell in ipairs(L.OuterCells) do
    for j,at in ipairs(L.outerSpots(cell)) do
        local spot=table.freeze({lane=cell.lane,kind=(cellIndex+j-2)%#C.Birds+1,
            x=at.x,z=at.z,cell=cell.id})
        assert(L.outerDeck(spot.x,spot.z))
        table.insert(O.Spots,spot);table.insert(O.All.Spots,spot)
    end
end
assert(#O.Spots==O.LegacySpotCount*9)
table.freeze(O.Spots);table.freeze(O.All.Spots);table.freeze(O.All)
function O.home(x,z) return x*x+(z-z0)^2<=O.Bank^2 or M.RescueCells.outerBank(x,z) end
function O.step(p,crew,t,x,z,supported)
    if not supported or not M.onWalkable("outer",x,z) then return end
    if O.home(x,z) then
        if #p.flock==0 then return end
        -- No named starter pier order inflation and no outer gold. Verified landed wave daring is included.
        local worth=R.worth(p,O.All)
        local n=R.release(p,O.All,t,true)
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
    if R.full(p,C) then return end
    for _,i in ipairs(C.nearby(O.Spots,x,z,C.Radius)) do
        local kind=R.capture(p,O.All,crew,O.StartId+i)
        if kind then return "Found",kind,false end
    end
    return nil
end
return table.freeze(O)