-- All distances in studs, times in seconds relative to a replicated round epoch.
local C = {
    Bank = 18, Limit = 6, Refill = 11, Goal = 24, Boost = 12,
    Floor = 6, Radius = 4.7, Speed = 20, WaveSpeed = 14, JumpClearance = 2.8,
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
    Spots = {},
}
for lane, dir in ipairs(C.Lanes) do
    for _,spec in ipairs({{29,0,1},{43,0,2},{55,-10,lane+2},{55,10,7},{73,0,1},{95,0,8}}) do
        table.insert(C.Spots, {lane=lane,kind=spec[3],x=dir.x*spec[1]-dir.z*spec[2],z=dir.z*spec[1]+dir.x*spec[2]})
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
function C.locate(x,z)
    if math.abs(x)>math.abs(z) then
        return if x>0 then 2 else 4, math.abs(x),math.abs(z)
    end
    return if z<0 then 1 else 3, math.abs(z),math.abs(x)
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
