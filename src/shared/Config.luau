-- All distances in studs, times in seconds relative to a replicated round epoch.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local Cells=if scriptRef then require(scriptRef.Parent.RescueCellLayout) else require("./RescueCellLayout")
local C = {
    Bank = 18, Limit = 6, Refill = 7, Goal = 24, Boost = 12,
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
        table.insert(C.Spots, {lane=lane,kind=spec[3],x=dir.x*spec[1]-dir.z*spec[2],z=dir.z*spec[1]+dir.x*spec[2]})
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
function C.contact(distance,along,outwardSpeed)
    if not distance or along<=C.Bank then return nil end
    local speed=C.WaveSpeed+outwardSpeed
    if speed<=0 or distance<along-3.2 then return nil end
    local seconds=math.max(0,distance-along-3.2)/speed
    if distance-C.WaveSpeed*seconds<19 then return nil end
    return seconds
end
return C
