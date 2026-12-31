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
-- Every path stays on walkable deck.
local function onDeck(x,z) return M.onStarter(x,z) end
local ok=true
local function walk(p) for i=2,#p do for s=0,1,.02 do ok=ok and onDeck(p[i-1][1]+(p[i][1]-p[i-1][1])*s,p[i-1][2]+(p[i][2]-p[i-1][2])*s) end end end
for _,a in ipairs({{0,0},{12,12},{-15,9},{0,-40},{55,14},{-8,70},{3,92}}) do
    for _,s in ipairs(C.Spots) do walk(T.path(C,a[1],a[2],s.x,s.z,M)) end
    local hx,hz=T.home(C,a[1],a[2],M);walk(T.path(C,a[1],a[2],hx,hz,M)) walk(T.path(C,a[1],a[2],8,8,M))
end
for _,cell in ipairs(M.RescueCells.StarterCells) do
    for _,s in ipairs(M.RescueCells.starterSpots(cell)) do
        walk(T.path(C,s.x,s.z,cell.x,cell.z,M))
        walk(T.path(C,s.x,s.z,106,-182,M))
    end
end
check("every trail stays on the deck",ok)
local m=T.marks({{0,0},{10,0},{10,10}},3,4,1,9)
check("arrows turn the corner with the path",#m==5 and m[1][1]==4 and m[1][3]==1 and m[4][1]==10 and m[4][2]==6 and m[4][4]==1)
