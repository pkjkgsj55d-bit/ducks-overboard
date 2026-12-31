local E=require("../src/shared/LanternEcho")
local C=require("../src/shared/Config")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local run=E.new()
for i=1,40 do E.grow(run,i%3+1) end
local repeats=false
for i=2,40 do if run.pattern[i]==run.pattern[i-1] then repeats=true end assert(run.pattern[i]>=1 and run.pattern[i]<=4) end
check("no lantern twice in a row",not repeats)
run=E.new() for _=1,3 do E.grow(run,2) end
check("right steps then a full round",E.press(run,run.pattern[1])=="right" and E.press(run,run.pattern[2])=="right" and E.press(run,run.pattern[3])=="round")
E.grow(run,1) check("a new round starts from the first lantern",run.at==1)
check("a wrong step is caught",E.press(run,run.pattern[1]%4+1)=="wrong" and E.score(run)==3)
local safe=true
for i,p in ipairs(E.Pads) do
    local _,along=C.locate(p.x,p.z)
    safe=safe and along+E.Tile<C.Bank and E.padAt(p.x,p.z)==i and not E.inMiddle(p.x,p.z)
    -- Walking straight between any two tiles never touches a third.
    for j,q in ipairs(E.Pads) do for s=0,1,.02 do local hit=E.padAt(p.x+(q.x-p.x)*s,p.z+(q.z-p.z)*s) assert(hit==nil or hit==i or hit==j,"crosses another tile") end end
end
check("tiles are apart and out of reach of waves",safe)
check("the pace has a floor",E.beat(1)>E.beat(5) and E.beat(99)>=.38)
local M=require("../src/shared/MapExpansionPolicy")
local T=require("../src/shared/FirstTrail")
local P=require("../src/shared/PierDash")
-- This is the conservative complete authored footprint, including poles,
-- lamps and tile rims, not merely the middle's trigger radius.
local footprint=5.5
assert(M.hubDistrict(-12.5,-12.5)=="rescue","old center was on the new bank elbow")
assert(E.Center.x==12.5 and E.Center.z==-12.5,"approved new corner")
for i=0,360 do
    local x=E.Center.x+footprint*math.cos(math.rad(i))
    local z=E.Center.z+footprint*math.sin(math.rad(i))
    assert(M.onLegacyStarter(x,z) and M.hubDistrict(x,z)==nil,"Lantern art leaves the old bank")
end
local function pointSegment(px,pz,a,b)
    local dx,dz=b[1]-a[1],b[2]-a[2]
    local d=dx*dx+dz*dz
    local t=if d>0 then math.clamp(((px-a[1])*dx+(pz-a[2])*dz)/d,0,1) else 0
    return math.sqrt((px-a[1]-t*dx)^2+(pz-a[2]-t*dz)^2)
end
local function closest(path,center)
    local best=math.huge
    for i=2,#path do best=math.min(best,pointSegment(center.x,center.z,path[i-1],path[i])) end
    return best
end
local west=T.path(C,-14,0,106,-182,M)
assert(closest(west,{x=-12.5,z=-12.5})<footprint,"old art overlap reproduced from west bank")
local min=math.huge
for _,d in ipairs(C.Lanes) do
    local first=T.path(C,M.Hub.spawn.x,M.Hub.spawn.z,29*d.x,29*d.z,M)
    min=math.min(min,closest(first,E.Center))
    local home=T.path(C,29*d.x,29*d.z,14*d.x,14*d.z,M)
    min=math.min(min,closest(home,E.Center))
    for _,eggZ in ipairs({-182,-202}) do
        local eggs=T.path(C,14*d.x,14*d.z,106,eggZ,M)
        min=math.min(min,closest(eggs,E.Center))
    end
    local gate=T.path(C,14*d.x,14*d.z,-106,-192,M)
    min=math.min(min,closest(gate,E.Center))
end
assert(min>footprint,"canonical FirstTrail route crosses Lantern art")
local dashGap=math.sqrt((P.Pad.x-E.Center.x)^2+(P.Pad.z-E.Center.z)^2)
assert(dashGap>P.Pad.r+.3+footprint)
for _,gate in ipairs(P.Gates) do
    assert(math.sqrt((gate.x-E.Center.x)^2+(gate.z-E.Center.z)^2)>8+footprint)
end
for _,gate in ipairs(M.Gates) do
    assert(math.sqrt((gate.x-E.Center.x)^2+(gate.z-E.Center.z)^2)>gate.width/2+footprint)
end
assert(math.sqrt((M.Hub.eggs.x-E.Center.x)^2+(M.Hub.eggs.z-E.Center.z)^2)>M.Hub.eggs.r+footprint)
print("PASS Lantern true bank footprint, old elbow overlap, canonical guide routes clear",min,"studs minimum")
