-- Pier Dash: a friendly race through a flag on each pier and back to the start pad. Pure rules.
local P={}
P.Pad=table.freeze({x=-13.5,z=13.5,r=2.7})
P.Along=60           -- how far out each flag stands
P.Early=4            -- how far before the flag line already counts
P.Gather=6           -- seconds friends have to step on the pad together
P.Limit=150          -- a race that takes longer than this simply ends
P.Home=24            -- the round deck
P.Jump=14            -- a longer move between two accepted positions is a trip home by wave
P.Washed=4           -- seconds that adds, so a wave is never a shortcut
-- One per pier, in the same order as Config.Lanes. The unit test keeps the two in step.
P.Gates=table.freeze({
    table.freeze({x=0,z=-P.Along}),table.freeze({x=P.Along,z=0}),
    table.freeze({x=0,z=P.Along}),table.freeze({x=-P.Along,z=0}),
})
function P.onPad(x,z) return (x-P.Pad.x)^2+(z-P.Pad.z)^2<=P.Pad.r^2 end
function P.new(start) return {leg=1,start=start,x=P.Pad.x,z=P.Pad.z} end
function P.target(leg) return P.Gates[leg] or P.Pad end
-- Out past the flag line on the right pier. Jumping a wave right at the flag still counts after landing.
local function past(leg,x,z)
    local g=P.Gates[leg]
    local out=(x*g.x+z*g.z)/P.Along
    return out>=P.Along-P.Early and math.abs(x*g.z-z*g.x)/P.Along<=18
end
-- x,z must come from movement the harbor accepted. walking: the player is on the deck, two positions in a row.
function P.step(run,x,z,walking)
    if (x-run.x)^2+(z-run.z)^2>P.Jump^2 and x*x+z*z<=P.Home^2 then run.start-=P.Washed end
    run.x,run.z=x,z
    if not walking then return nil end
    if run.leg<=#P.Gates then
        if not past(run.leg,x,z) then return nil end
        run.leg+=1
        return "gate"
    end
    return if P.onPad(x,z) then "done" else nil
end
function P.clock(seconds) return string.format("%d:%04.1f",math.floor(seconds/60),math.floor(seconds%60*10)/10) end
return table.freeze(P)
