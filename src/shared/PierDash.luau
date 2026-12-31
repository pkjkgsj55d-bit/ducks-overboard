-- Pier Dash: a friendly race through a flag on each pier and back to the start pad. Pure rules.
local P={}
P.Pad=table.freeze({x=-13.5,z=13.5,r=2.7})
P.Along=60           -- how far out each flag stands
P.Reach=6            -- how close counts as passing a flag
P.Gather=6           -- seconds friends have to step on the pad together
P.Limit=150          -- a race that takes longer than this simply ends
P.Pace=30            -- fastest honest running, in studs per second
P.Burst=14           -- how far a late batch of positions may move at once; the harbor itself allows 11
P.Low,P.High=6,18    -- body heights that count as being on the deck
P.Sky=75             -- higher than any earned jump
P.Washed=4           -- seconds added when a wave carries a racer home, so it is never a shortcut
-- One per pier, in the same order as Config.Lanes. The unit test keeps the two in step.
P.Gates=table.freeze({
    table.freeze({x=0,z=-P.Along}),table.freeze({x=P.Along,z=0}),
    table.freeze({x=0,z=P.Along}),table.freeze({x=-P.Along,z=0}),
})
function P.onPad(x,z) return (x-P.Pad.x)^2+(z-P.Pad.z)^2<=P.Pad.r^2 end
function P.new(start) return {leg=1,start=start} end
function P.target(leg) return P.Gates[leg] or P.Pad end
-- Checks the whole step since the last look, so nobody can run past a flag between two checks.
local function passes(ax,az,x,z,at,reach)
    local dx,dz=x-ax,z-az
    local long=dx*dx+dz*dz
    local s=if long>0 then math.clamp(((at.x-ax)*dx+(at.z-az)*dz)/long,0,1) else 0
    return (ax+dx*s-at.x)^2+(az+dz*s-at.z)^2<=reach*reach
end
-- A racer's path must be unbroken. A move nobody could run is never counted, and neither is anything after it,
-- until the player is back where they were or the harbor has set them down in its middle.
function P.step(run,x,y,z,t)
    if not (x==x and y==y and z==z) then run.held=true return nil end
    local deck=y>=P.Low and y<=P.High
    if not run.x then run.x,run.z,run.t,run.credit,run.deck=x,z,t,P.Burst,deck return nil end
    if run.held then
        local home=deck and x*x+z*z<=64
        if not home and not (deck and (x-run.x)^2+(z-run.z)^2<=36) then return nil end
        if home and run.x^2+run.z^2>64 then run.start-=P.Washed end
        run.held,run.x,run.z,run.t,run.credit,run.deck=false,x,z,t,3,deck
        return nil
    end
    local credit=math.min(P.Burst,run.credit+math.max(0,t-run.t)*P.Pace)-math.sqrt((x-run.x)^2+(z-run.z)^2)
    if credit<0 or y>P.Sky then
        run.held=true
        return if y>P.Sky then nil else P.step(run,x,y,z,t)
    end
    local hit=deck and run.deck and passes(run.x,run.z,x,z,P.target(run.leg),if run.leg>#P.Gates then P.Pad.r else P.Reach)
    run.x,run.z,run.t,run.credit,run.deck=x,z,t,credit,deck
    if not hit then return nil end
    run.leg+=1
    return if run.leg>#P.Gates+1 then "done" else "gate"
end
function P.clock(seconds) return string.format("%d:%04.1f",math.floor(seconds/60),math.floor(seconds%60*10)/10) end
return table.freeze(P)
