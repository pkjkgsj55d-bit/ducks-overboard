-- All distances in studs, times in seconds relative to a replicated round epoch.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local Cells=if scriptRef then require(scriptRef.Parent.RescueCellLayout) else require("./RescueCellLayout")
local WaveGeometry=if scriptRef then require(scriptRef.Parent.StarterWaveGeometry) else require("./StarterWaveGeometry")
local C = {
    StarterWaveHalfDepth=WaveGeometry.HalfDepth, StarterWaveHalfSpan=WaveGeometry.HalfSpan, StarterWaveTop=WaveGeometry.Top,
    Bank = 18, Limit = 30, Refill = 7, Goal = 24, Boost = 12,
    Floor = 6, Radius = 4.7, Speed = 20, WaveSpeed = 14, JumpClearance = 2.8,
    -- Push-your-luck extras. A plain six-bird trip still pays exactly 21.
    GoldBonus = 8, DaringCap = 12, BuddyWindow = 4, BuddyStars = 3, BuddyFlock = 3,
    -- Falling in hurts instead of resetting. A hidden seabed lets players wade and jump back up.
    Sea = 3, WaterLine = 3.6, Wade = 12, SoakShare = .2, SoakEvery = 1.2,
    SaveEnabled = false, AnalyticsEnabled = false,
    Lanes = {
        {name="Poppy", x=0,z=-1, color="F4504E"},
        {name="Honey", x=1,z=0, color="FFB522"},
        {name="Lilac", x=0,z=1, color="A275F3"},
        {name="Bluebell", x=-1,z=0, color="318CFA"},
    },
    Birds = {
        {name="Sunny",color="FFDC43"}, {name="Pip",color="FFF6DD"},
        {name="Guava",color="FF8194"}, {name="Sprout",color="83EBAD"},
        {name="Plum",color="BE9CFF"}, {name="Skipper",color="60D6FF"},
        {name="Mango",color="FF9B35"}, {name="Midnight",color="58629F"},
    },
    -- Index matches Rescue.Unlocks.
    Hats = {"Plain","Visor","Crown","Beanie","Party","Halo"},
    -- Titles. Each threshold is exactly the start of a level in Mission: 1, 2, 4, 6, 9, 14 and 20.
    Ranks = {
        {name="Paddler",need=0,color="FFF8E4"}, {name="Deckhand",need=15,color="63EDD3"},
        {name="Lifeguard",need=75,color="FF795E"}, {name="Wave Rider",need=175,color="60D6FF"},
        {name="Captain",need=400,color="BE9CFF"}, {name="Harbor Hero",need=975,color="FFD045"},
        {name="Sea Legend",need=1995,color="FF8194"},
    },
    -- One small goal at a time. Any order can be swapped for free in the log.
    Orders = {
        {kind="flock",need=3,goal=1,reward=5,text="Bring 3 home in one trip",tip="Pass the first duck and keep walking"},
        {kind="leap",goal=1,reward=6,text="Jump a wave with a duck",tip="Jump when the top bar says JUMP NOW"},
        {kind="lane",goal=3,reward=6,text="Rescue 3 from %s pier",tip="Signs at the far end name each pier"},
        {kind="flock",need=6,goal=1,reward=10,text="Bring 6 home in one trip",tip="Side docks hold two of the six"},
        {kind="gold",goal=1,reward=10,text="Bring home a golden duck",tip="Follow the beam of light. Leave room for it"},
        {kind="piers",need=2,goal=1,reward=12,text="Visit 2 piers in one trip",tip="Walk around the deck outside the ring"},
        {kind="leap",goal=3,reward=12,text="Jump 3 waves with ducks",tip="They do not need to be in one trip"},
        {kind="rescue",goal=20,reward=12,text="Rescue 20 more ducks",tip="Any duck from any pier counts"},
    },
    Spots = {},
}
for lane, dir in ipairs(C.Lanes) do
    for _,spec in ipairs({{29,0,1},{43,0,2},{55,-10,lane+2},{55,10,7},{73,0,1},{95,0,8}}) do
        local x,z=dir.x*spec[1]-dir.z*spec[2],dir.z*spec[1]+dir.x*spec[2]
        -- Stable Lilac site18 on the same beach, clear of the ferry prompt.
        if lane==3 and spec[1]==95 then x,z=11.5,104.5 end
        table.insert(C.Spots, {lane=lane,kind=spec[3],x=x,z=z})
    end
end
-- Preserve legacy IDs 1..24: the golden schedule and original rescue route
-- still index those exact six sites per pier. Add safely separated off-route
-- waiting ducks on the existing dry piers/side landings, not on the new hub.
C.CoreSpotCount=#C.Spots
local beachExtras={ -- distinct local decor leaves different free beach areas
    {{84.5,12},{94,11.5}},
    {{85.5,12},{95,11.5}},
    {{93.5,15}}, -- Lilac's inner beach is reserved for campfire/grass.
    {{84.5,12},{93.5,15}},
}
for lane,dir in ipairs(C.Lanes) do
    local spots={{46.3,-14},{46.3,14},{63.7,-14},{63.7,14}}
    for _,spec in ipairs(beachExtras[lane]) do table.insert(spots,spec) end
    for j,spec in ipairs(spots) do
        table.insert(C.Spots,{lane=lane,kind=(lane+j-2)%#C.Birds+1,
            x=dir.x*spec[1]-dir.z*spec[2],z=dir.z*spec[1]+dir.x*spec[2]})
    end
end
-- Append the new rescue cells only after the original 47 IDs.
local L=Cells
C.LegacySpotCount=#C.Spots
for cellIndex,cell in ipairs(L.StarterCells) do
    for j,spot in ipairs(L.starterSpots(cell)) do
        table.insert(C.Spots,table.freeze({lane=cell.lane,kind=(cellIndex+j-2)%#C.Birds+1,
            x=spot.x,z=spot.z,cell=cell.id}))
    end
end
assert(#C.Spots==C.LegacySpotCount*9)
-- Immutable-site spatial lookup. Built once per authored site table; queries
-- inspect only local buckets and preserve original ID ordering. Use the same
-- data for server contact/skills and client-only visibility selection.
local grids=setmetatable({}, {__mode="k"})
local cellSize=32
function C.nearby(spots,x,z,radius)
    if type(x)~="number" or type(z)~="number" or type(radius)~="number"
        or not (math.abs(x)<1e7 and math.abs(z)<1e7 and radius>=0 and radius<=512) then return {} end
    local grid=grids[spots]
    if not grid then
        grid={}
        for i,s in ipairs(spots) do
            local a,b=math.floor(s.x/cellSize),math.floor(s.z/cellSize)
            local col=grid[a]
            if not col then col={};grid[a]=col end
            local bucket=col[b]
            if not bucket then bucket={};col[b]=bucket end
            table.insert(bucket,i)
        end
        grids[spots]=grid
    end
    local ids={}
    local r2=radius*radius
    for a=math.floor((x-radius)/cellSize),math.floor((x+radius)/cellSize) do
        local col=grid[a]
        if col then
            for b=math.floor((z-radius)/cellSize),math.floor((z+radius)/cellSize) do
                local bucket=col[b]
                if bucket then
                    for _,i in ipairs(bucket) do
                        local s=spots[i]
                        if (s.x-x)^2+(s.z-z)^2<=r2 then table.insert(ids,i) end
                    end
                end
            end
        end
    end
    table.sort(ids)
    return ids
end
-- Select only the nearest visible private sites after exact radius/state
-- filtering. Caps are device presentation budgets, never pickup authority.
function C.nearest(spots,x,z,radius,limit,available)
    local ids=C.nearby(spots,x,z,radius)
    local selected={}
    for _,i in ipairs(ids) do
        if available(i) then
            local s=spots[i]
            table.insert(selected,{id=i,d=(s.x-x)^2+(s.z-z)^2})
        end
    end
    table.sort(selected,function(a,b)
        return a.d<b.d or (a.d==b.d and a.id<b.id)
    end)
    local out={}
    for i=1,math.min(#selected,limit) do table.insert(out,selected[i].id) end
    return out
end

-- Staggered forecasts. The long calm after each third breaker is a full-route window.
function C.wave(t, lane)
    local start = 10 + (lane-1)*3
    if t < start then return nil, start-t, 0 end
    local a = t-start
    local u = a%48
    local index = if u < 15 then 1 elseif u < 28 then 2 else 3
    local dist = 115 - (u-({0,15,28})[index])*C.WaveSpeed
    return if dist >= 19 then dist else nil, ({15,28,48})[index]-u, math.floor(a/48)*3+index
end
-- One golden duckling at a time, on a fixed public schedule. Same place for the whole crew,
-- but every player can rescue their own. Never the starter spot or the same pier twice running.
local goldLanes,goldSlots = {1,3,2,4,3,1,4,2},{5,3,6,2,4}
C.GoldFirst,C.GoldEvery,C.GoldStay = 20,45,32
function C.golden(t)
    if t < C.GoldFirst then return nil, C.GoldFirst-t, 0 end
    local n = math.floor((t-C.GoldFirst)/C.GoldEvery)
    local u = (t-C.GoldFirst)-n*C.GoldEvery
    if u >= C.GoldStay then return nil, C.GoldEvery-u, n+1 end
    return (goldLanes[n%8+1]-1)*6+goldSlots[n%5+1], C.GoldStay-u, n+1
end
function C.rank(points)
    local best = 1
    for i,r in ipairs(C.Ranks) do if points>=r.need then best=i end end
    return best
end
-- Orders repeat forever. The named pier changes each time around.
function C.order(index)
    local round = math.floor((index-1)/#C.Orders)
    local o = C.Orders[(index-1)%#C.Orders+1]
    local lane = (round+1)%#C.Lanes+1
    return o, lane, string.format(o.text, C.Lanes[lane].name)
end
function C.locate(x,z)
    -- The adjoining north coasts are Honey/Bluebell rescue lanes, even
    -- where their world |z| exceeds |x|. All legacy points remain unchanged.
    if math.abs(z)>=50 and math.abs(x)>=50 then
        for _,cell in ipairs(Cells.StarterCells) do
            if cell.near and math.abs(x-cell.x)<=cell.w/2 and math.abs(z-cell.z)<=cell.d/2 then
                return cell.lane,math.abs(x),math.abs(z)
            end
        end
    end
    if math.abs(x)>math.abs(z) then
        return if x>0 then 2 else 4, math.abs(x),math.abs(z)
    end
    return if z<0 then 1 else 3, math.abs(z),math.abs(x)
end
-- Everything a player can stand on, with a little edge tolerance.
function C.onBank(x,z)
    return x*x+z*z<=C.Bank^2 or Cells.starterBank(x,z)
end
function C.onPath(along,side,x,z)
    if x and z and Cells.starterDeck(x,z) then return true end
    return along<=23 or (along<=95 and side<=10) or
        (math.abs(along-55)<=11 and side<=19) or ((along-94)^2+side^2<=18^2)
end
-- Height of the soles for any avatar size.
function C.feet(root,human)
    return root.Position.Y-root.Size.Y/2-human.HipHeight-(if human.RigType.Name=="R6" then 2 else 0)
end
-- Time until the FRONT edge reaches the player, not the wave's center.
function C.contact(distance,along,outwardSpeed,side,bodyRadius)
    -- Same lateral reach as Rescue.breaker. A parallel meadow is outside the pier.
    if side and side>(if bodyRadius then C.StarterWaveHalfSpan+math.clamp(bodyRadius,.25,3) else 19) then return nil end
    if not distance or along<=C.Bank then return nil end
    local speed=C.WaveSpeed+outwardSpeed
    local half=if bodyRadius then C.StarterWaveHalfDepth+math.clamp(bodyRadius,.25,3) else 3.2
    if speed<=0 or distance<along-half then return nil end
    local seconds=math.max(0,distance-along-half)/speed
    if distance-C.WaveSpeed*seconds<19 then return nil end
    return seconds
end
-- Advisory timing only: physical collision remains server geometry.
function C.starterCue(power,outwardSpeed,bodyRadius)
    local apex=math.clamp(power,58,160)/196.2
    local radius=math.clamp(bodyRadius,.25,3)
    local half=(C.StarterWaveHalfDepth+radius)/math.max(C.WaveSpeed+outwardSpeed,1)
    local above=math.sqrt(math.max(0,apex^2-2*C.StarterWaveTop/196.2))
    return math.max(.08,apex-half),half<above-.02
end
return C
