local O=require("../src/shared/OuterRescueRoute")
local R=require("../src/shared/Rescue")
local C=require("../src/shared/Config")
local M=require("../src/shared/MapExpansionPolicy")
local L=require("../src/shared/RescueCellLayout")
local A,B=R.new(),R.new()
local crew={count=0,untilTime=0}
assert(#C.Spots==423 and O.StartId==423 and #O.Spots==279 and #O.All.Spots==702)
for i,spot in ipairs(O.Spots) do
    assert((if i<=O.LegacySpotCount then M.onWalkable("outer",spot.x,spot.z) else L.outerDeck(spot.x,spot.z)) and not O.home(spot.x,spot.z))
end
local a=O.Spots[1]
assert(O.step(A,crew,0,a.x,a.z,false)==nil)
assert(O.step(A,crew,0,0,0,true)==nil)
assert(O.step(A,crew,0,a.x,a.z,true)=="Found")
assert(O.step(A,crew,0,a.x,a.z,true)==nil)
assert(O.step(B,crew,0,a.x,a.z,true)=="Found")
assert(R.release(B,O.All,0,false)==1)
assert(#B.flock==0 and B.taken[O.StartId+1]==nil and #A.flock==1)
for i=2,6 do local s=O.Spots[i];assert(O.step(A,crew,0,s.x,s.z,true)=="Found") end
-- Keep original exact six-trip bank; six is no longer the cap.
assert(#A.flock==6 and not R.full(A,O.All))
assert(O.step(A,crew,1,0,420,false)==nil and A.total==0)
local event,n,score=O.step(A,crew,1,0,420,true)
assert(event=="Home" and n==6 and score==21 and A.total==6 and A.points==21 and crew.count==6)
assert(next(A.trip.lanes)==nil and A.trip.gold==0)
assert(O.step(A,crew,1,0,420,true)==nil and A.total==6)
assert(O.step(A,crew,1+C.Refill-.01,a.x,a.z,true)==nil)
assert(R.refresh(A,1+C.Refill))
assert(O.step(A,crew,1+C.Refill,a.x,a.z,true)=="Found")
assert(R.release(A,O.All,2+C.Refill,false)==1)
assert(A.total==6 and A.points==21 and A.taken[O.StartId+1]==nil)
-- Independently exercise the full new base capacity using actual Outer spots.
local big=R.new();local ownCrew={count=0,untilTime=0}
for i=1,30 do local spot=O.Spots[i];assert(O.step(big,ownCrew,0,spot.x,spot.z,true)=="Found") end
assert(#big.flock==30 and R.full(big,O.All))
local extra=O.Spots[31]
assert(O.step(big,ownCrew,0,extra.x,extra.z,true)==nil and #big.flock==30)
local event,n,score=O.step(big,ownCrew,1,0,420,true)
assert(event=="Home" and n==30 and score==165 and big.total==30 and big.best==30)
print("PASS 279 Outer route spots, private captures, exact six-bank and new thirty cap/bank, no replay, refill, loss, no named starter order")
