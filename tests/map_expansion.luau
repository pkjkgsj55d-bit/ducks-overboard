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
test("physical collectable union approximately ninefold, prior linked map retained",function()
    -- Compare source-geometry union, never sea/bounds rectangle or nonrescue hub.
    local legacy=0
    for x=-111.0+.125,111,.25 do for z=-111.0+.125,M.Link.seamZ,.25 do
        if M.onLegacyStarter(x,z) then legacy+=.25*.25 end
    end end
    assert(legacy>10800.5 and legacy<11250)
    local beforeOuter=0
    local old=M.Zones.outer
    local function oldOuter(x,z)
        if M.onLink("outer",x,z) then return true end
        for i=1,5 do local p=old.islands[i];if (x-p.x)^2+(z-p.z)^2<=p.r^2 then return true end end
        for i=1,4 do local b=old.bridges[i];if math.abs(x-b.x)<=b.w/2 and math.abs(z-b.z)<=b.d/2 then return true end end
        return false
    end
    for x=-256.5,257,1 do for z=124.5,677,1 do if oldOuter(x,z) then beforeOuter+=1 end end end
    assert((legacy+beforeOuter)/10800.5>=9.5 and (legacy+beforeOuter)/10800.5<=10.5,"prior linked map retained")
    for _,c in ipairs(M.RescueCells.StarterCells) do
        for x=c.x-c.w/2,c.x+c.w/2,4 do for z=c.z-c.d/2,c.z+c.d/2,4 do
            assert(L.height(x,z)==L.Floor,"terrain on new starter rescue floor")
        end end
    end
    local starterRescue=0
    for x=-349.5,350,1 do for z=-149.5,124,1 do
        if M.onLegacyStarter(x,z) or (M.RescueCells.starterDeck(x,z) and not M.onVista(x,z)) then starterRescue+=1 end
    end end
    local added=area("outer",M.Zones.outer.bounds,1)
    local ratio=(starterRescue+added)/(legacy+beforeOuter)
    print("physical dry collectable sq studs before",legacy+beforeOuter,"new",starterRescue+added,"ratio",ratio)
    assert(ratio>=8.5 and ratio<=9.5)
    assert((M.Zones.outer.bounds.maxX-M.Zones.outer.bounds.minX)/514>=3)
    print("starter rescue union",starterRescue,"outer rescue union",added)
    -- The near playable field is genuinely present, not a scaled camera or
    -- a distant map count. Closest new cell corner is within 66 studs.
    local nearBefore,nearAfter=0,0
    for x=-140,140,1 do for z=-244,-52,1 do
        if x*x+(z+192)^2<=140^2 then
            -- Original prior 8-cell locations for matched same-radius comparison.
            for _,xx in ipairs({-300,-180,180,300}) do
                for _,zz in ipairs({-58,58}) do
                    if math.abs(x-xx)<=50 and math.abs(z-zz)<=50 then nearBefore+=1 end
                end
            end
            if M.starterCell(x,z) and not M.onVista(x,z) then nearAfter+=1 end
        end
    end end
    print("near-spawn new collectable district area within radius140 before",nearBefore,"after",nearAfter)
    assert(nearBefore==0 and nearAfter>=9000)
    for x=-250,250,.25 do for _,z in ipairs({-180,-164,-148}) do assert(M.onVista(x,z) and M.onStarter(x,z)) end end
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
