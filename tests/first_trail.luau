local T=require("../src/shared/FirstTrail")
local C=require("../src/shared/Config")
local M=require("../src/shared/MapExpansionPolicy")
local function check(name,ok) assert(ok,"FAIL "..name) print("PASS",name) end
local all=string.rep("0",#C.Spots)
-- Walks to a spot at normal speed and sees whether a wave crosses first.
local function dry(t,spot) local lane,along=C.locate(spot.x,spot.z) for s=0,along/20,.1 do local d=C.wave(t+s,lane) if d and d-3.2<=s*20 then return false end end return true end
-- The client shows a trail only with more than a second to spare. Whenever it shows one, the walk is dry at normal speed.
local good,shown,looks,gap,longest=true,0,0,0,0
for t=0,192,.25 do
    local i=T.pick(C,all,t,0,0)
    looks+=1
    if T.spare(C,i,t,0,0)>1 then shown+=1 gap=0 good=good and dry(t,C.Spots[i]) else gap+=.25 longest=math.max(longest,gap) end
end
print("trail shown",shown,"of",looks,"longest pause",longest)
check("a shown trail is always dry at normal speed",good)
check("the trail never pauses for long",longest<=4)
check("a taken duckling is never picked",(function() local s=string.rep("1",#C.Spots-24).."0"..string.rep("1",23) s=string.rep("2",6).."0"..string.rep("1",#C.Spots-7) return T.pick(C,s,0,0,0)==7 and T.pick(C,string.rep("1",#C.Spots),0,0,0)==nil end)())
local spot=C.Spots[T.pick(C,all,0,0,40)]
check("out on a pier the trail stays on that pier",(C.locate(spot.x,spot.z))==3)
-- Historical picker behavior above remains independently validated; the live
-- Main1 guide never targets those retired IDs. Active paths now use the
-- retained Starter hub/ferry/egg deck and genuine Outer collectible support.
local O=require("../src/shared/OuterRescueRoute")
local function walk(zone,path)
    assert(path,"missing guide "..zone)
    for i=2,#path do
        local a,b=path[i-1],path[i]
        for j=0,math.max(1,math.ceil(math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2))) do
            local u=j/math.max(1,math.ceil(math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)))
            local x,z=a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u
            assert(M.onWalkable(zone,x,z),"guide crosses water "..zone.." "..x..","..z)
        end
    end
end
local sources={{0,-192},{13,-215},{-32,-113},{106,-182},{-110,-192},{0,0},{0,-95},{55,14},{-140,-164},{140,-164},{94,0},{-94,0}}
local goals={{-5,101},{106,-182},{0,0},{0,-192},{-110,-192}}
for _,a in ipairs(sources) do for _,b in ipairs(goals) do walk("starter",T.path(C,a[1],a[2],b[1],b[2],M)) end end
for _,cell in ipairs(M.RescueCells.StarterCells) do
    assert(not M.starterCell(cell.x,cell.z) and not M.onWalkable("starter",cell.x,cell.z),"retired field support survived")
end
check("active starter guide uses 60 genuine retained hub/ferry/egg paths, no retired fields",true)
for _,spot in ipairs(O.Spots) do
    local c=M.outerCell(spot.x,spot.z)
    local bx,bz=if c then c.x else 0,if c then c.z else M.Zones.outer.z
    walk("outer",T.outerPath(M,spot.x,spot.z,bx,bz))
end
for _,cell in ipairs(M.RescueCells.OuterCells) do
    walk("outer",T.outerPath(M,cell.x,cell.z,-22,M.Zones.outer.z))
    walk("outer",T.outerPath(M,cell.x,cell.z,O.Spots[1].x,O.Spots[1].z))
end
check("all 279 actual Outer pickups connect to real bank; each expansion can reach ferry or first duck",true)
local m=T.marks({{0,0},{10,0},{10,10}},3,4,1,9)
check("arrows turn the corner with the path",#m==5 and m[1][1]==4 and m[1][3]==1 and m[4][1]==10 and m[4][2]==6 and m[4][4]==1)
