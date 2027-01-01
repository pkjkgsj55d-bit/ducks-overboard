-- Background islands: clear of play, varied, inside terrain limits.
local L=require("../src/shared/Landscape")
local C=require("../src/shared/Config")
local M=require("../src/shared/MapExpansionPolicy")
local worst=0
for x=-L.Clear,L.Clear,5 do for z=-L.Clear,L.Clear,5 do
    if x*x+z*z<=L.Clear^2 then assert(L.height(x,z)==L.Floor,"land inside the clear zone") end
end end
print("PASS open water around every pier, breaker and sailboat")
for i,s in ipairs(L.Islands) do
    local x0,y0,z0,nx,ny,nz=L.bounds(s)
    assert(x0%4==0 and y0%4==0 and z0%4==0,"grid")
    worst=math.max(worst,nx*ny*nz)
    assert(nx*ny*nz<4194304,"region too large")
    local peak=-99
    for a=0,nx do for b=0,nz do
        local x,z=x0+a*4,z0+b*4
        local h=L.sample(s,x,z)
        if h then
            peak=math.max(peak,h)
            assert(h<y0+ny*4,"peak clipped on island "..i)
            assert(not ((a==0 or a==nx or b==0 or b==nz) and h>L.Sea),"shore cut off on island "..i)
        end
    end end
    assert(peak>L.Sea+s.h*.45 and peak<=L.Sea+2.6+s.h*1.25+.01,"island "..i.." height "..peak)
end
print("PASS islands fit their terrain regions, largest "..worst.." voxels")
local seen={}
for i,s in ipairs(L.Islands) do
    local n=L.scatter(s,6,i,L.Sea+4,999,.8,function(x,h,z)
        seen[L.cover(h,L.slope(x,z))]=true
        assert(math.abs(h-L.height(x,z))<1e-6)
        assert(math.max(math.abs(x),math.abs(z))>125)
    end)
    assert(n>=3,"no room for trees on island "..i)
end
assert(seen.Grass and seen.LeafyGrass)
assert(L.Clear>=125 and C.Floor==6)
print("PASS scenery lands on dry ground, away from play")
for _,r in ipairs(L.Lanes) do
    assert(r-8>125,"boat lane inside play")
    for i=0,719 do for off=-6,6,3 do
        local x,z=L.boatAt(r+off,math.rad(i/2))
        assert(L.height(x,z)<2,"boat lane "..r.." runs aground")
        assert(not M.onWalkable("starter",x,z) and not M.onWalkable("outer",x,z),"boat lane enters playable district")
    end end
end
print("PASS drifting boats stay in open water")
