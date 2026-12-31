-- Sprinting and fatigue. The server decides, the client runs the same rules to feel instant.
local S={
    Max=100, Walk=20, Sprint=28, Winded=16,
    Drain=18, DrainPerDuck=1.8,         -- alone about 5.5 s of running, with six ducks about 3.5 s
    Rest=26, Stroll=15, Home=2,         -- recovery per second still or walking, doubled inside the ring
    Recovered=35,                       -- once empty, no sprint until back to this
    Grace=.35,                          -- late poses from a sprint that just ended
    Allowance=36, WalkAllowance=26,     -- movement budget for the server's speed check
}
function S.new() return {value=S.Max,winded=false,running=false} end
-- Advance by dt seconds. Returns true while sprinting.
function S.step(s,dt,wants,moving,ducks,home)
    dt=math.clamp(dt,0,.5)
    s.running=wants==true and moving and not s.winded and s.value>0
    if s.running then
        s.value=math.max(0,s.value-dt*(S.Drain+S.DrainPerDuck*ducks))
        if s.value<=0 then s.winded,s.running=true,false end
    else
        s.value=math.min(S.Max,s.value+dt*(if moving then S.Stroll else S.Rest)*(if home then S.Home else 1))
        if s.winded and s.value>=S.Recovered then s.winded=false end
    end
    return s.running
end
function S.speed(s,wading,wade)
    if wading then return math.min(wade,S.Winded) end
    return if s.winded then S.Winded elseif s.running then S.Sprint else S.Walk
end
return S
