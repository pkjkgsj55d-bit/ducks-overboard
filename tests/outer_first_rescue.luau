-- Outer-first route: stable historical IDs, genuine private collectible/order evidence.
local O=require("../src/shared/OuterRescueRoute")
local R=require("../src/shared/Rescue")
local C=require("../src/shared/Config")
local M=require("../src/shared/MapExpansionPolicy")
assert(O.StartId==423 and #O.Spots==279)
local function state()
    local p=R.new();p.starterRescueDisabled=#C.Spots;return p
end
local A,B=state(),state()
local crew={count=0,untilTime=0}
for i=1,O.StartId do
    assert(not R.canCapture(A,crew,i))
    assert(R.capture(A,C,crew,i)==nil and R.capture(A,O.All,crew,i)==nil)
end
assert(#A.flock==0 and not next(A.taken))
local species,lanes={},{}
local last
for n=0,15 do
    local at=C.GoldFirst+n*C.GoldEvery
    local id,left,seq=O.golden(at)
    assert(id>O.StartId and seq==n+1 and left==C.GoldStay)
    local site=O.All.Spots[id]
    assert(M.onWalkable("outer",site.x,site.z) and not O.home(site.x,site.z))
    assert(last~=site.lane)
    species[site.kind]=true;lanes[site.lane]=true;last=site.lane
    assert(O.golden(at+C.GoldStay)==nil)
    assert(O.golden(at+C.GoldEvery-0.001)==nil)
end
for i=1,#C.Birds do assert(species[i]) end
for i=1,4 do assert(lanes[i]) end
local id,_,num=O.golden(C.GoldFirst)
crew.golden,crew.goldNumber=id,num
local s=O.All.Spots[id]
for _,p in ipairs({A,B}) do
    local event,kind,gold=O.step(p,crew,C.GoldFirst,s.x,s.z,true)
    assert(event=="Found" and kind==s.kind and gold)
    assert(not O.step(p,crew,C.GoldFirst,s.x,s.z,true))
end
A.order,B.order=5,5
for _,p in ipairs({A,B}) do
    local event,n,score=O.step(p,crew,C.GoldFirst+1,0,420,true)
    assert(event=="Home" and n==1 and score==1+C.GoldBonus)
    assert(p.trip.gold==1 and p.trip.lanes[s.lane]==1 and p.gold[s.kind])
    R.progress(p,C,event,0)
    assert(p.order==6 and p.total==1)
    assert(not O.step(p,crew,C.GoldFirst+1,0,420,true))
end
assert(crew.count==2)
-- genuine two-route order, not merely walking elsewhere, then next named lane.
for _,localId in ipairs({1,4}) do
    local q=O.Spots[localId];assert(O.step(A,crew,60,q.x,q.z,true)=="Found")
end
assert(O.step(A,crew,61,0,420,true)=="Home")
R.progress(A,C,"Home",0);assert(A.order==7 and A.trip.lanes[1]==1 and A.trip.lanes[2]==1)
for round=0,3 do
    local p=state();p.order=3+round*#C.Orders
    local order,lane,words=O.order(p.order)
    assert(order.kind=="lane" and words:find(O.LaneNames[lane],1,true))
    local n=0
    for _,q in ipairs(O.Spots) do
        if q.lane==lane and n<3 then assert(O.step(p,crew,70,q.x,q.z,true)=="Found");n+=1 end
    end
    assert(n==3 and O.step(p,crew,71,0,420,true)=="Home")
    R.progress(p,C,"Home",0);assert(p.order==4+round*#C.Orders)
end
print("PASS outer-first 423 inert IDs, eight Golden species, 16 schedule boundaries, private two-player capture/bank, genuine multi-route and four cyclic named orders")
