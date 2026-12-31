local B=require("../src/shared/ScenicBoundaryPolicy")
local M=require("../src/shared/MapExpansionPolicy")
local L=require("../src/shared/Landscape")
local groups=0
local function test(name,f) f(); groups+=1; print("PASS",name) end
test("three complete scalloped rings and bounded part budget",function()
    local parts=0
    for _,zone in ipairs(B.Zones) do
        local heights,foliage={},0
        for i=1,B.Segments do
            local s=B.segment(zone,i)
            heights[s.height]=true
            parts+=3
            if s.foliage then parts+=2; foliage+=1 end
            assert(s.width/2>(zone.r+s.depth/2)*math.tan(math.pi/B.Segments),"perimeter gap")
            assert(s.height>=34 and s.height<=64 and s.capHeight>=5 and s.capHeight<=9)
        end
        local n=0
        for _ in pairs(heights) do n+=1 end
        assert(n>=5 and foliage==6)
    end
    assert(parts==252)
end)
test("all segment corners lie inside assigned visual seas and outside play",function()
    for _,zone in ipairs(B.Zones) do
        assert(zone.r-B.Depth/2>=zone.landRadius+18)
        for i=1,B.Segments do
            local s=B.segment(zone,i)
            for _,p in ipairs(B.corners(s)) do
                assert(p.x>=zone.sea.minX and p.x<=zone.sea.maxX and p.z>=zone.sea.minZ and p.z<=zone.sea.maxZ,"boundary outside visual sea")
                assert((p.x-zone.x)^2+(p.z-zone.z)^2>zone.landRadius^2)
                assert(not M.onWalkable(zone.id,p.x,p.z))
            end
        end
    end
end)
test("starter boat lanes and all actual route/wave extents stay clear",function()
    local starter=B.Zones[1]
    for _,r in ipairs(L.Lanes) do assert(r+14<starter.r-B.Depth/2) end
    for _,zone in ipairs({B.Zones[2],B.Zones[3]}) do
        local geometry=M.Zones[zone.id]
        for _,p in ipairs(geometry.islands) do
            local reach=math.sqrt((p.x-zone.x)^2+(p.z-zone.z)^2)+p.r
            assert(reach<=zone.landRadius)
        end
        for _,route in ipairs(geometry.routes) do
            assert(route.start+M.WaveBand/2<zone.r-B.Depth/2)
        end
    end
    for _,g in ipairs(M.Gates) do
        local zone=if g.from=="starter" then starter else (if g.from=="outer" then B.Zones[2] else B.Zones[3])
        local radial=math.sqrt((g.x-zone.x)^2+(g.z-zone.z)^2)
        assert(radial+g.width/2<zone.r-B.Depth/2-20)
    end
end)
print("Scenic boundary groups passed:",groups)
