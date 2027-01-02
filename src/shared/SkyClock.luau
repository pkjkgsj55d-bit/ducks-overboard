-- What the sky shows right now. Usually that is DayNight's clock. World events keep their own fixed schedule, so when a
-- night event starts in daylight, the sun sets for it first, and a day event gets its sun. Afterwards the sky moves on
-- to the real time of day. Only the look of the sky changes.
local script=getfenv().script
local function need(name) return if script then require(script.Parent[name]) else nil end
local D=need("DayNight") or require("./DayNight")
local E=need("WorldEvents") or require("./WorldEvents")
local S={Ramp=60}
S.Night=table.freeze({blood_moon=true,meteor_shower=true,celestial_starlight=true})
S.Day=table.freeze({solar_flare=true,eclipse=true})
-- The eclipse keeps the sun low over the sea, where players can see it and Roblox paints the sky dark.
S.Low=table.freeze({from=650,to=690})
local function ease(k) return k*k*(3-2*k) end
-- The short way round: forward, unless that would race through most of a day.
local function way(gap)
    gap%=D.Cycle
    return if gap>900 then gap-D.Cycle else gap
end
-- Where the sky starts and ends for an event, in seconds of the day.
local function plan(from,to,id)
    local night,day=S.Night[id],S.Day[id]
    if not night and not day then return nil end
    local low,high=if night then D.Day+60 else 60,if night then D.Cycle-60 else D.Day-80
    if id=="eclipse" then low,high=S.Low.from,S.Low.to end
    local r=D.at(from).second
    local a=r
    if r<low or r>high then
        -- The night (or day) only just ended: hold on to its last light. Otherwise move on to the next one.
        local back,ahead=(r-high)%D.Cycle,(low-r)%D.Cycle
        a=if back<=300 and back<ahead then high else low
    end
    local rate=math.min(1,(high-a)/(to-from))
    return {from=from,to=to,a=a,rate=rate,last=a+(to-from)*rate,keep=a==r and rate==1}
end
local function around(t)
    for _,at in ipairs({t,t+S.Ramp,t-S.Ramp}) do
        local s=E.at(math.max(0,at))
        -- The event of this half hour, whether or not it is still running.
        local id=E.at(s.startTime).event.id
        if t>=s.startTime-S.Ramp and t<s.endTime+S.Ramp then return plan(s.startTime,s.endTime,id) end
    end
    return nil
end
-- The second of the day to show, and whether the sky is moving faster than usual.
function S.at(t)
    local real=D.at(t).second
    local p=around(t)
    if not p or p.keep then return real,false end
    if t<p.from then
        local k=ease(1-(p.from-t)/S.Ramp)
        local start=D.at(p.from).second
        return (real+way(p.a-start)*k)%D.Cycle,p.a~=start
    elseif t<=p.to then return p.a+(t-p.from)*p.rate,false end
    local k=ease((t-p.to)/S.Ramp)
    local gap=way(D.at(p.to).second-p.last)
    return (real-gap*(1-k))%D.Cycle,gap~=0
end
return table.freeze(S)
