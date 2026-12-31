-- Pier Dash: a friendly race through a flag on each pier and back to the start pad. Pure rules.
local P={}
P.Pad=table.freeze({x=-13.5,z=13.5,r=2.7})
P.Along=60           -- how far out each flag stands
P.Reach=6            -- how close counts as passing a flag
P.Gather=6           -- seconds friends have to step on the pad together
P.Limit=150          -- a race that takes longer than this simply ends
P.Jump=14            -- a longer move in one check is a trip home by wave, not running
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
local function passes(run,x,z,at,reach)
    local ax,az=run.x or x,run.z or z
    local dx,dz=x-ax,z-az
    local long=dx*dx+dz*dz
    if long>P.Jump^2 then ax,az,dx,dz,long=x,z,0,0,0 end
    local s=if long>0 then math.clamp(((at.x-ax)*dx+(at.z-az)*dz)/long,0,1) else 0
    return (ax+dx*s-at.x)^2+(az+dz*s-at.z)^2<=reach*reach
end
function P.step(run,x,z)
    local at=P.target(run.leg)
    local hit=passes(run,x,z,at,if run.leg>#P.Gates then P.Pad.r else P.Reach)
    if run.x and (x-run.x)^2+(z-run.z)^2>P.Jump^2 then run.start-=P.Washed end
    run.x,run.z=x,z
    if not hit then return nil end
    run.leg+=1
    return if run.leg>#P.Gates+1 then "done" else "gate"
end
function P.clock(seconds) return string.format("%d:%04.1f",math.floor(seconds/60),math.floor(seconds%60*10)/10) end
return table.freeze(P)
