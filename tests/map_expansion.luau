local M=require("../src/shared/MapExpansionPolicy")
local L=require("../src/shared/Landscape")
local groups=0
local function test(name,f) f(); groups+=1; print("PASS",name) end
local function eq(a,b) assert(a==b,tostring(a).." ~= "..tostring(b)) end
local function area(id,bounds,step)
    local n=0
    for x=bounds.minX+step/2,bounds.maxX,step do
        for z=bounds.minZ+step/2,bounds.maxZ,step do
            if M.onWalkable(id,x,z) then n+=1 end
        end
    end
    return n*step*step
end
test("physical walkable union is approximately 10x, not 10x each axis",function()
    local starter=area("starter",M.StarterBounds,.25)
    local added=area("outer",M.Zones.outer.bounds,.5)
    local ratio=(starter+added)/starter
    print("area sq studs starter",starter,"outer",added,"main map total",starter+added,"ratio",ratio)
    local legacy=0
    for x=-111.0+.125,111,.25 do for z=-111.0+.125,M.Link.seamZ,.25 do
        if M.onLegacyStarter(x,z) then legacy+=.25*.25 end
    end end
    assert(legacy>10800.5 and legacy<11250)
    local original=10800.5
    assert((legacy+added)/original>=9.5 and (legacy+added)/original<=10.5,"prior linked map retained")
    local originalRatio=(starter+added)/original
    print("physical linked union plus grand hub versus original",originalRatio)
    assert(starter>26000 and originalRatio>11.5)
    for x=-106,106,.25 do assert(M.onWalkable("starter",x,M.Hub.spawn.z),"egg/portal bridge gap") end
    for z=-162,-20,.25 do assert(M.onWalkable("starter",-32,z),"dry rescue spine gap") end
    for x=-32,-8,.25 do assert(M.onWalkable("starter",x,-20),"bank elbow gap") end
    for i=0,120 do local t=i/120;assert(M.onWalkable("starter",-32*t,-192+30*t),"plaza to spine gap") end
    for z=0,M.Zones.outer.z,.25 do
        local id=if z<M.Link.seamZ then "starter" else "outer"
        assert(M.onWalkable(id,0,z),"physical centerline gap z="..z)
    end
    local second=area("stormglass",M.Zones.stormglass.bounds,1)
    print("second map physical area",second)
    assert(second>60000)
end)
test("every route bridge is fully connected, hub and shores are walkable",function()
    for id,zone in pairs(M.Zones) do
        eq(M.onWalkable(id,zone.spawn.x,zone.spawn.z),true)
        for _,p in ipairs(zone.islands) do
            eq(M.onWalkable(id,p.x,p.z),true)
            if p.route>0 then
                local route=zone.routes[p.route]
                local dx,dz=route.dx,route.dz
                local distance=math.abs(p.x-zone.x)+math.abs(p.z-zone.z)
                for a=0,distance,1 do
                    assert(M.onWalkable(id,zone.x+dx*a,zone.z+dz*a),"gap on "..p.id)
                end
                -- Two side shelter centres outside huge-wave span, inside island.
                for _,s in ipairs({-1,1}) do
                    local side=p.r-17
                    assert(side-6>route.span/2)
                    assert(M.onWalkable(id,p.x-dz*s*side,p.z+dx*s*side))
                end
            end
        end
        eq(M.onWalkable(id,zone.sea.minX+3,zone.sea.minZ+3),false)
    end
end)
test("linked Main1 shares original sea, scenery remains outside playable district",function()
    local outer=M.Zones.outer.sea
    local storm=M.Zones.stormglass.sea
    eq(outer.minZ,120)
    assert(storm.minX>900 and storm.minX>outer.maxX)
    for _,s in ipairs(L.Islands) do
        local x,_,z,nx,_,nz=L.bounds(s)
        local x1,z1=x+nx*L.Voxel,z+nz*L.Voxel
        for _,sea in ipairs({outer,storm}) do
            assert(x1<=sea.minX or x>=sea.maxX or z1<=sea.minZ or z>=sea.maxZ,"Terrain overlap")
        end
    end
    eq(M.visualZone(0,420),"outer")
    eq(M.visualZone(1680,1200),"stormglass")
    eq(M.visualZone(0,0),nil)
end)
test("all gates physically in source zone and fail closed, main spawn gate exact",function()
    local main2
    for _,g in ipairs(M.Gates) do
        assert(M.onWalkable(g.from,g.x,g.z),"gate not on land")
        local arrival=M.arrival(g.to)
        assert(M.onWalkable(g.to,arrival.x,arrival.z),"arrival not on land")
        local ok,reason=M.gateDecision(g.id,{serverVerified=true,emptyFlock=true,zone=g.from,x=g.x,z=g.z,map2EarnedUnlock=true})
        eq(ok,false); eq(reason,"not_integrated")
        if g.id=="main2_gate" then main2=g end
        if g.id=="main1_ferry" then eq(g.requiresEarnedUnlock,false) end
    end
    assert(main2 and main2.from=="starter" and main2.to=="stormglass" and main2.requiresEarnedUnlock)
    assert(main2.width>=24 and main2.height>=28)
    assert(M.hubDistrict(main2.x,main2.z)=="portals")
    local H=M.Hub.portals
    local radial=math.sqrt((main2.x-H.x)^2+(main2.z-H.z)^2)
    assert(radial+main2.width/2+2<H.r,"actual gate and aperture on portal pavilion")
    eq(M.PortalsWired,false); eq(M.HazardsWired,false)
    eq(M.gateDecision("unknown",nil),false)
end)
test("huge wave class heights, safe calm, absolute clock and starter isolation",function()
    local expected={giant=14,breaker=24,tsunami=38}
    for zoneId,zone in pairs(M.Zones) do
        for lane,route in ipairs(zone.routes) do
            local seen={}
            for cycle=0,2 do
                local t=cycle*M.WavePeriod+(lane-1)*9
                local w=M.waveAt(zoneId,lane,t)
                eq(w.height,expected[w.id]); eq(w.clearance,w.height); eq(w.width,6.4); seen[w.id]=true
                eq(w.front,route.start)
                local after=M.waveAt(zoneId,lane,t+1)
                eq(after.front,route.start-w.speed)
                eq(M.waveAt(zoneId,lane,t+15),nil)
                eq(M.waveAt(zoneId,lane,t+63),nil)
            end
            assert(seen.giant and seen.breaker and seen.tsunami)
        end
    end
    local absolute=math.floor(1798675200/M.WavePeriod)*M.WavePeriod
    assert(M.waveAt("outer",1,absolute))
    eq(M.waveAt("starter",1,0),nil)
    eq(M.waveAt("outer",1,0/0),nil)
end)
print("Map expansion groups passed:",groups)
