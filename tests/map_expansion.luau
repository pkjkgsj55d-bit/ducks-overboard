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
test("retired starter fields have no active deck; exact Outer collectable union retained",function()
    -- Frozen old catalog metadata remains for stable site IDs, but every
    -- former field center, bank, and bridge has lost physical authority.
    assert(#M.RescueCells.StarterCells==8 and #M.RescueCells.StarterBridges==0 and #M.RescueCells.Corners==0)
    for _,c in ipairs(M.RescueCells.StarterCells) do
        assert(not M.starterCell(c.x,c.z) and not M.RescueCells.starterBank(c.x,c.z) and not M.onStarter(c.x,c.z))
        for x=c.x-c.w/2,c.x+c.w/2,4 do for z=c.z-c.d/2,c.z+c.d/2,4 do
            assert(L.height(x,z)==L.Floor,"terrain creates retired field support")
            assert(M.onStarter(x,z)==(M.onLegacyStarter(x,z) or M.hubDistrict(x,z)~=nil or M.RescueCells.onFerryWalk(x,z)))
        end end
    end
    -- Exact independently measured pre-retirement Outer geometry area.
    local added=area("outer",M.Zones.outer.bounds,1)
    assert(added==879282,"Outer playable union changed")
    assert((M.Zones.outer.bounds.maxX-M.Zones.outer.bounds.minX)/514>=3)
    for x=-150,150,.25 do for _,z in ipairs({-180,-164,-148}) do assert(M.onVista(x,z) and M.onStarter(x,z)) end end
    assert(not M.onVista(-151,-164) and not M.onVista(151,-164))
    -- Original Poppy water gap remains water, not a paved-over hazard.
    for z=-138,-25,1 do
        assert(not M.onStarter(23,z) and not M.onStarter(29,z))
    end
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
        if id=="outer" then
            for _,sign in ipairs({-1,1}) do
                for x=0,600,.25 do for _,side in ipairs({-6,0,6}) do
                    assert(M.onWalkable(id,sign*x,420+side),"outer satellite connector gap")
                end end
                for z=420,1500,.25 do for _,side in ipairs({-6,0,6}) do
                    assert(M.onWalkable(id,sign*600+side,z),"outer satellite spine gap")
                end end
            end
        end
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
test("bounded foot footprint does not change center-based walkability",function()
    assert(M.onWalkable("starter",33,8.5))
    assert(not M.onWalkable("starter",33,9.6) and M.onFooting("starter",33,9.6))
    assert(not M.onFooting("starter",33,9.8))
    local z=245-math.sqrt(82^2-60^2)
    assert(not M.onWalkable("outer",60,z-.55) and M.onFooting("outer",60,z-.55))
    assert(not M.onFooting("outer",60,z-3))
    assert(not M.onFooting("outer",0/0,420) and not M.onFooting("bogus",0,0))
end)
print("Map expansion groups passed:",groups)
