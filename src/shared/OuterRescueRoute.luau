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
O.LaneNames=table.freeze({"Coral Watch","Sunken Market","Mangrove Reach","Moon Bay"})
function O.order(index)
    local o,lane=C.order(index)
    local adapted=table.clone(o)
    local names=O.LaneNames
    if o.kind=="lane" then adapted.text="Rescue 3 from %s";adapted.tip="Collect ducklings on the named Outer route"
    elseif o.kind=="leap" then adapted.tip="South challenge: earn a jump high enough to clear the crest"
    elseif o.kind=="piers" then adapted.text="Bank ducks from 2 routes in one trip";adapted.tip="Use the connected islands without banking early"
    elseif o.kind=="gold" then adapted.tip="Look for the golden duck marker; leave room for it"
    elseif o.kind=="flock" then adapted.tip="Collect from the calm Outer routes before banking"
    elseif o.kind=="rescue" then adapted.tip="All banked ducklings count" end
    return adapted,lane,string.format(adapted.text,names[lane])
end
local goldSites=table.freeze({16,20,2,4,29,7,31,9})
function O.golden(t)
    if t<C.GoldFirst then return nil,C.GoldFirst-t,0 end
    local n=math.floor((t-C.GoldFirst)/C.GoldEvery)
    local u=t-C.GoldFirst-n*C.GoldEvery
    if u>=C.GoldStay then return nil,C.GoldEvery-u,n+1 end
    return O.StartId+goldSites[n%#goldSites+1],C.GoldStay-u,n+1
end
function O.home(x,z) return x*x+(z-z0)^2<=O.Bank^2 or M.RescueCells.outerBank(x,z) end
function O.step(p,crew,t,x,z,supported)
    if not supported or not M.onWalkable("outer",x,z) then return end
    if O.home(x,z) then
        if #p.flock==0 then return end
        -- Count actual carried outer sites before release; legacy pure callers retain their prior contract.
        local worth,gold=R.worth(p,O.All)
        local lanes={}
        if p.starterRescueDisabled then
            for _,id in ipairs(p.flock) do
                local from=O.All.Spots[id]
                if id>O.StartId and from then lanes[from.lane]=(lanes[from.lane] or 0)+1 end
            end
        end
        local n=R.release(p,O.All,t,true)
        p.trip={n=n,gold=if p.starterRescueDisabled then gold else 0,lanes=lanes}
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
        local kind,shiny=R.capture(p,O.All,crew,O.StartId+i)
        if kind then return "Found",kind,shiny end
    end
    return nil
end
return table.freeze(O)