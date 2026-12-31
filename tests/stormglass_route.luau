local C=require("../src/shared/Config")
local O=require("../src/shared/OuterRescueRoute")
local S=require("../src/shared/StormglassRescueRoute")
local R=require("../src/shared/Rescue")
local M=require("../src/shared/MapExpansionPolicy")
assert(#C.Spots==423 and #O.All.Spots==702 and S.StartId==702 and #S.Spots==9 and #S.All.Spots==711)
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
-- Keep original six-bank and later distinct beacon progress untouched.
assert(#A.flock==6 and not R.full(A,S.All))
assert(S.step(A,crew,1,1680,1200,false)==nil and A.total==0)
local event,n,score=S.step(A,crew,1,1680,1200,true)
assert(event=="Home" and n==6 and score==21 and A.total==6 and crew.count==6)
assert(next(A.trip.lanes)==nil and A.trip.gold==0 and A.points==21)
assert(S.step(A,crew,1,1680,1200,true)==nil and A.total==6)
assert(R.release(B,S.All,2,false)==1 and B.total==0)
assert(S.step(A,crew,1+C.Refill-.01,a.x,a.z,true)==nil)
assert(R.refresh(A,1+C.Refill))
assert(S.step(A,crew,1+C.Refill,a.x,a.z,true)=="Found")
assert(R.release(A,S.All,2+C.Refill,false)==1 and A.total==6)
assert(S.beaconBits(A)=="111111000" and S.beaconBits(B)=="000000000")
assert(S.beaconRoute(S.beaconBits(A),1) and not S.beaconRoute(S.beaconBits(A),3))
for i=7,9 do local spot=S.Spots[i];assert(S.step(A,crew,14,spot.x,spot.z,true)=="Found") end
local old=A.points
local event,n,score,finale=S.step(A,crew,15,1680,1200,true)
assert(event=="Home" and n==3 and finale==true and A.points==old+score+75)
assert(S.beaconBits(A)=="111111111" and S.beaconCount(S.beaconBits(A))==9)
assert(S.step(A,crew,16,1680,1200,true)==nil)
R.refresh(A,30)
assert(S.step(A,crew,30,a.x,a.z,true)=="Found")
old=A.points
event,n,score,finale=S.step(A,crew,31,1680,1200,true)
assert(event=="Home" and n==1 and not finale and A.points==old+score)
-- All nine distinct remote pickups fit under the new 30 base carry cap.
local big=R.new();local ownCrew={count=0,untilTime=0}
for i,spot in ipairs(S.Spots) do
    assert(S.step(big,ownCrew,0,spot.x,spot.z,true)=="Found")
    assert(#big.flock==i and not R.full(big,S.All))
end
assert(R.capacity(big,S.All)==30)
local event,n,score,finale=S.step(big,ownCrew,1,1680,1200,true)
assert(event=="Home" and n==9 and score==39 and finale and big.total==9 and big.points==114)
assert(S.beaconBits(big)=="111111111")
print("PASS Stormglass 9 unique physical pickups/three routes, separate IDs, exact six-bank and all-nine trip under thirty cap, refill, no cross-zone/duplicate reward")
