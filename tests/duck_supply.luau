-- Exact pure supply/density and legacy route preservation; no fixture grants.
local C=require("../src/shared/Config")
local R=require("../src/shared/Rescue")
local M=require("../src/shared/MapExpansionPolicy")
local O=require("../src/shared/OuterRescueRoute")
local S=require("../src/shared/StormglassRescueRoute")
local L=require("../src/shared/RescueCellLayout")
assert(C.CoreSpotCount==24 and C.LegacySpotCount==47 and O.LegacySpotCount==31 and #C.Spots==423 and #O.Spots==279 and #S.Spots==9)
assert(O.StartId==423 and S.StartId==702)
local legacy={{29,0,1},{43,0,2},{55,-10,0},{55,10,7},{73,0,1},{95,0,8}}
for lane,dir in ipairs(C.Lanes) do
    for i,sp in ipairs(legacy) do
        local s=C.Spots[(lane-1)*6+i]
        if lane==3 and i==6 then assert(s.x==11.5 and s.z==104.5 and s.lane==3) -- exact intentional site18 exception
        else assert(s.x==dir.x*sp[1]-dir.z*sp[2] and s.z==dir.z*sp[1]+dir.x*sp[2]) end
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
    local lane,along,side=C.locate(s.x,s.z)
    assert(lane==s.lane and s.x*s.x+s.z*s.z>C.Bank*C.Bank)
    if i<=C.LegacySpotCount then assert(M.onWalkable("starter",s.x,s.z) and C.onPath(along,side))
    else assert(not M.onStarter(s.x,s.z) and not L.starterBank(s.x,s.z),"retired site retains support") end
    if i>C.CoreSpotCount and i<=C.LegacySpotCount then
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
    assert((if i<=O.LegacySpotCount then M.onWalkable("outer",s.x,s.z) else L.outerDeck(s.x,s.z)) and not O.home(s.x,s.z))
    for j=1,i-1 do
        local q=O.Spots[j]
        assert((q.x-s.x)^2+(q.z-s.z)^2>(2*C.Radius)^2)
    end
    if i>15 and i<=O.LegacySpotCount then
        local along=(s.x)*C.Lanes[s.lane].x+(s.z-420)*C.Lanes[s.lane].z
        assert(along==130 or along==200)
    end
end
-- Stable retired Starter IDs retain exact spacing/index data, but must have
-- no active physical support. Outer sites still lie on genuine deck.
-- Spatial queries agree with independent brute force.
for _,spec in ipairs({{C.Spots,L.StarterCells,47,function(x,z) return not M.onStarter(x,z) end,L.starterBank},{O.Spots,L.OuterCells,31,L.outerDeck,L.outerBank}}) do
    local spots,cells,count,deck,bank=table.unpack(spec)
    for _,cell in ipairs(cells) do
        local n=0
        for _,s in ipairs(spots) do
            if s.cell~=cell.id then continue end
            n+=1
            assert((s.x-cell.x)^2+(s.z-cell.z)^2>(L.bankR+C.Radius)^2)
            assert(math.abs(s.x-cell.x)>C.Radius+7 and math.abs(s.z-cell.z)>C.Radius+7)
            for i=0,7 do
                local a=i*math.pi/4
                assert(deck(s.x+1.25*math.cos(a),s.z+1.25*math.sin(a)))
            end
        end
        assert(n==count)
    end
    for i,s in ipairs(spots) do
        local ids=C.nearby(spots,s.x,s.z,C.Radius)
        assert(#ids==1 and ids[1]==i)
        for _,radius in ipairs({15,58,95}) do
            local indexed=C.nearby(spots,s.x,s.z,radius)
            local brute={}
            for j,q in ipairs(spots) do if (q.x-s.x)^2+(q.z-s.z)^2<=radius^2 then table.insert(brute,j) end end
            assert(table.concat(indexed,",")==table.concat(brute,","))
            local near=C.nearest(spots,s.x,s.z,radius,14,function(id) return id~=i end)
            assert(#near==math.min(14,#indexed-1))
            local last=0
            for _,id in ipairs(near) do
                local d=(spots[id].x-s.x)^2+(spots[id].z-s.z)^2
                assert(d>=last and id~=i);last=d
            end
        end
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
print("PASS retired starter423 IDs/outer279/storm9; nearest starter",nearest,"personal supply7/5/3.5/3; stable cooldowns/no replay")
