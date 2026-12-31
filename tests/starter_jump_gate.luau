local J=require("../src/shared/JumpProgressionPolicy")
local M=require("../src/shared/Mission")
local inv={version=2,stacks={},slots={},receipts={}}
local noPets={}
local function power(xp,lifetime)
    return assert(J.entitlement(M.level(xp),lifetime,inv,noPets))
end
assert(M.need(10)==495)
assert(power(494,500).stage==3)
assert(power(495,499).stage==3)
assert(power(495,500).stage==4 and power(495,500).power==128)
assert(power(40,40).power==82)
assert(power(175,150).power==104)
local flight=assert(J.beginFlight(128,6,10,10+1/30))
for i=1,39 do
    local t=i/30
    local feet=6+math.max(0,128*t-98.1*t*t)
    assert(J.sampleFlight(flight,feet,10+t))
end
assert(not J.sampleFlight(flight,70,10.1))
local bounds={minX=-125,maxX=125,minZ=-125,maxZ=125}
assert(J.horizontal({x=124,z=0,time=0,credit=4},125,0,.03,26,bounds))
assert(not J.horizontal({x=124,z=0,time=0,credit=4},126,0,.03,26,bounds))
assert(not J.horizontal(nil,0,0,.03,26,bounds))
print("PASS starter stage4 exact XP495 and lifetime500, stage3 below either, legitimate >.95s flight, retained +/-125 bounds")
