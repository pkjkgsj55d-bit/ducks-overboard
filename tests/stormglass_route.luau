local C=require("../src/shared/Config")
local O=require("../src/shared/OuterRescueRoute")
local S=require("../src/shared/StormglassRescueRoute")
local R=require("../src/shared/Rescue")
local M=require("../src/shared/MapExpansionPolicy")
assert(#C.Spots==24 and #O.All.Spots==39 and S.StartId==39 and #S.Spots==9 and #S.All.Spots==48)
local seen={}
for i,spot in ipairs(S.All.Spots) do
    local key=spot.x..":"..spot.z
    assert(not seen[key],"duplicate pickup")
    seen[key]=i
    if i>S.StartId then
        assert(M.onWalkable("stormglass",spot.x,spot.z) and not S.home(spot.x,spot.z))
        assert(not M.onWalkable("outer",spot.x,spot.z) and not M.onWalkable("starter",spot.x,spot.z))
    end
end
assert(S.home(1680,1200) and not S.home(1680,1228))
local A,B=R.new(),R.new()
local crew={count=0,untilTime=0}
local a=S.Spots[1]
assert(S.step(A,crew,0,a.x,a.z,false)==nil)
assert(S.step(A,crew,0,0,1200,true)==nil)
assert(S.step(A,crew,0,a.x,a.z,true)=="Found")
assert(S.step(A,crew,0,a.x,a.z,true)==nil)
assert(S.step(B,crew,0,a.x,a.z,true)=="Found")
for i=2,6 do local s=S.Spots[i];assert(S.step(A,crew,0,s.x,s.z,true)=="Found") end
local q=S.Spots[7]
assert(S.step(A,crew,0,q.x,q.z,true)==nil and #A.flock==6)
assert(S.step(A,crew,1,1680,1200,false)==nil and A.total==0)
local event,n,score=S.step(A,crew,1,1680,1200,true)
assert(event=="Home" and n==6 and score==21 and A.total==6 and crew.count==6)
assert(next(A.trip.lanes)==nil and A.trip.gold==0 and A.points==21)
assert(S.step(A,crew,1,1680,1200,true)==nil and A.total==6)
assert(R.release(B,S.All,2,false)==1 and B.total==0)
assert(S.step(A,crew,11,a.x,a.z,true)==nil)
assert(R.refresh(A,12))
assert(S.step(A,crew,12,a.x,a.z,true)=="Found")
assert(R.release(A,S.All,13,false)==1 and A.total==6)
print("PASS Stormglass 9 unique physical pickups/three routes, separate IDs, personal six cap/refill, exact ordinary bank and no cross-zone/duplicate reward")
