-- Exact pure supply/density and legacy route preservation; no fixture grants.
local C=require("../src/shared/Config")
local R=require("../src/shared/Rescue")
local M=require("../src/shared/MapExpansionPolicy")
local O=require("../src/shared/OuterRescueRoute")
local S=require("../src/shared/StormglassRescueRoute")
assert(C.CoreSpotCount==24 and #C.Spots==48 and #O.Spots==31 and #S.Spots==9)
assert(O.StartId==48 and S.StartId==79)
local legacy={{29,0,1},{43,0,2},{55,-10,0},{55,10,7},{73,0,1},{95,0,8}}
for lane,dir in ipairs(C.Lanes) do
    for i,sp in ipairs(legacy) do
        local s=C.Spots[(lane-1)*6+i]
        assert(s.x==dir.x*sp[1]-dir.z*sp[2] and s.z==dir.z*sp[1]+dir.x*sp[2])
        assert(s.kind== (if i==3 then lane+2 else sp[3]))
    end
end
local function segmentDistance(x,z,a,b)
    local dx,dz=b.x-a.x,b.z-a.z
    local d=dx*dx+dz*dz
    local t=if d>0 then math.clamp(((x-a.x)*dx+(z-a.z)*dz)/d,0,1) else 0
    return math.sqrt((x-a.x-t*dx)^2+(z-a.z-t*dz)^2)
end
local nearest=math.huge
for i,s in ipairs(C.Spots) do
    assert(M.onWalkable("starter",s.x,s.z) and s.x*s.x+s.z*s.z>C.Bank*C.Bank)
    local lane,along,side=C.locate(s.x,s.z)
    assert(lane==s.lane and C.onPath(along,side))
    if i>C.CoreSpotCount then
        -- New extras cannot be accidentally taken on an exact old first/full route.
        local old={ {x=0,z=0} }
        for j=1,6 do table.insert(old,C.Spots[(lane-1)*6+j]) end
        table.insert(old,{x=0,z=0})
        for j=1,#old-1 do
            assert(segmentDistance(s.x,s.z,old[j],old[j+1])>C.Radius)
        end
        -- Preserve the pickup-free bank/transport bypass on narrow piers.
        assert(side>=11.5 and side-5.7>C.Radius)
    end
    for j=1,i-1 do
        local q=C.Spots[j]
        local d=math.sqrt((q.x-s.x)^2+(q.z-s.z)^2)
        nearest=math.min(nearest,d)
        assert(d>2*C.Radius)
    end
end
for i,s in ipairs(O.Spots) do
    assert(M.onWalkable("outer",s.x,s.z) and not O.home(s.x,s.z))
    for j=1,i-1 do
        local q=O.Spots[j]
        assert((q.x-s.x)^2+(q.z-s.z)^2>(2*C.Radius)^2)
    end
    if i>15 then
        local along=(s.x)*C.Lanes[s.lane].x+(s.z-420)*C.Lanes[s.lane].z
        assert(along==130 or along==200)
    end
end
for i,expected in ipairs({7,5,3.5,3.5,3,3,3,3}) do assert(R.refillFor(C,i)==expected) end
for _,invalid in ipairs({0,-99,math.huge,0/0,"bad"}) do assert(R.refillFor(C,invalid)==7) end
assert(R.refillFor(C,nil)==7)
local team={count=0,untilTime=0}
local a,b=R.new(),R.new()
a.refillSeconds=3.5;b.refillSeconds=5
assert(R.capture(a,C,team,25) and R.capture(b,C,team,25))
assert(R.capture(a,C,team,25)==nil and R.capture(b,C,team,25)==nil)
assert(R.release(a,C,20,true)==1 and R.release(b,C,20,true)==1)
assert(a.taken[25]==23.5 and b.taken[25]==25)
a.refillSeconds=7 -- future departures cannot extend or shorten this deadline
assert(not R.refresh(a,23.49) and R.refresh(a,23.5) and b.taken[25]==25)
assert(R.capture(a,C,team,25) and R.release(a,C,24,false)==1 and a.taken[25]==nil)
assert(a.total==1 and b.total==1)
print("PASS starter48/outer31/storm9; nearest starter",nearest,"personal supply7/5/3.5/3; stable cooldowns/no replay")
