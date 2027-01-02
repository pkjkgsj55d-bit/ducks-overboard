-- Pure state transitions. No clocks, remotes, Roblox objects or I/O.
local R = {}
function R.new()
    return {flock={}, taken={}, seen={}, total=0,best=0,points=0, lastWave={}, trim=1, jumps=0,
        gold={}, carriedGold={}, lastGold=0, daring=0, order=1, orderCount=0, rank=1, news={}}
end
R.Unlocks = {0,5,20,45,90,160}
function R.setTrim(p,n)
    local need=type(n)=="number" and R.Unlocks[n]
    if need and p.total>=need then
        p.trim=n
        return true
    end
    return false
end
-- Only a server-installed synchronous callback may raise the ordinary limit.
-- Re-read at capture time (including a skill callback between heartbeats):
-- private purchased carry level only; replicated attributes cannot grant capacity.
function R.capacity(p,c)
    local base=c.Limit
    if type(p.readCarryLimit)=="function" then
        local ok,limit=pcall(p.readCarryLimit)
        if ok and type(limit)=="number" and limit%1==0 and limit>=base and limit<=120 then return limit end
    end
    return base
end
-- Base capacity never falls below thirty. Avoid recreating profile proof for
-- ordinary early-tier captures; above-base capture still re-reads it.
function R.full(p,c)
    local held=#p.flock
    return held>=c.Limit and held>=R.capacity(p,c)
end
-- Original triangular XP through six actual ducks, then a capped marginal
-- reward for additional actual ducks. Larger carry flocks don't change XP per duck.
function R.worth(p,c)
    local n,gold=#p.flock,0
    for _ in pairs(p.carriedGold) do gold+=1 end
    local normal=math.min(n,6)
    return normal*(normal+1)/2+math.max(0,n-normal)*6+p.daring+gold*c.GoldBonus, gold
end
-- Personal refill supply; only server Dock supplies a ready/live same-zone
-- population. Existing outstanding cooldown deadlines do not change when
-- someone arrives or leaves. Pure callers default to the solo rate.
function R.refillFor(c,active)
    if type(active)~="number" or active~=active or math.abs(active)==math.huge then active=1 end
    active=math.clamp(math.floor(active),1,5)
    local reduction=if active==1 then 0 elseif active==2 then 2 elseif active<=4 then 3.5 else 4
    return math.max(3,c.Refill-reduction)
end
function R.release(p,c,t,success)
    local n=#p.flock
    local refill=p.refillSeconds
    if type(refill)~="number" or refill~=refill or refill<3 or refill>c.Refill then refill=c.Refill end
    for _,id in ipairs(p.flock) do
        p.taken[id]=if success then t+refill else nil
        if success then
            p.seen[c.Spots[id].kind]=true
            if p.carriedGold[id] then p.gold[c.Spots[id].kind]=true end
        end
    end
    -- A lost golden duckling can be tried again while its beam is still lit.
    if not success and next(p.carriedGold) then p.lastGold=0 end
    table.clear(p.flock)
    table.clear(p.carriedGold)
    p.daring=0
    if success then
        p.total+=n
        p.best=math.max(n,p.best)
    end
    return n
end
function R.refresh(p,t)
    local dirty=false
    for i,expiry in pairs(p.taken) do
        if t>=expiry then p.taken[i]=nil; dirty=true end
    end
    return dirty
end
function R.validStep(last,x,y,z,t,allowance)
    if not (math.abs(x)<=125 and math.abs(z)<=125 and y>=-10 and y<=54) then return false end
    if not last then return x*x+z*z<=24^2 end
    local d=math.clamp(t-last.time,0,1)
    -- Small burst budget for batched character replication, not a per-frame allowance.
    local nextCredit=math.min(11,last.credit+d*(allowance or 26))-math.sqrt((last.x-x)^2+(last.z-z)^2)
    if nextCredit < 0 or math.abs(y-last.y)>12+70*d then return false end
    return true,nextCredit
end
-- One authoritative capture path shared by physical contact and bounded pet skills.
function R.canCapture(p,team,i)
    if p.starterRescueDisabled and i<=p.starterRescueDisabled then return false,false end
    local shiny=team.golden==i and p.lastGold~=team.goldNumber and p.taken[i]~=math.huge
    return shiny or not p.taken[i],shiny
end
function R.capture(p,c,team,i)
    local spot=c.Spots[i]
    if not spot or R.full(p,c) then return nil end
    local available,shiny=R.canCapture(p,team,i)
    if not available then return nil end
    p.taken[i]=math.huge
    table.insert(p.flock,i)
    if shiny then
        p.carriedGold[i]=true
        p.lastGold=team.goldNumber
    end
    return spot.kind,shiny
end
-- One breaker against one player. Returns Leap, Shield, Wave or nothing.
function R.waveContact(p,c,t,hits,shield)
    p.lastWaveContact=p.lastWaveContact or {}
    for _,h in ipairs(hits) do
        if h.contact and p.lastWaveContact[h.lane]~=h.cycle then
            p.lastWaveContact[h.lane]=h.cycle
            if p.waveTraversals then p.waveTraversals[h.lane]=nil end
            p.lastWave[h.lane]=h.cycle
            if shield and shield() then return "Shield",1 end
            return "Wave",R.release(p,c,t,false)
        end
    end
    return nil
end
function R.breaker(p,c,t,lane,along,side,jump,previous,shield,hits)
    if hits~=nil then
        local event,value=R.waveContact(p,c,t,hits,shield)
        if event then return event,value end
        p.waveTraversals=p.waveTraversals or {}
        local touched={}
        for _,h in ipairs(hits) do
            touched[h.lane]=true
            local q=p.waveTraversals[h.lane]
            if h.lane==lane and h.clear and h.sideClear and not h.phaseEdge and p.lastWave[lane]~=h.cycle then
                if h.entry>1e-5 then
                    q={cycle=h.cycle,sign=if h.u0<0 then -1 else 1}
                    p.waveTraversals[lane]=q
                end
                if q and q.cycle==h.cycle and h.exit<1-1e-5 then
                    p.waveTraversals[lane]=nil
                    if q.sign*h.u1<0 then
                        p.lastWave[lane]=h.cycle
                        p.jumps+=1
                        local gain=math.min(#p.flock,c.DaringCap-p.daring)
                        p.daring+=gain
                        return "Leap",gain,#p.flock
                    end
                end
            else p.waveTraversals[h.lane]=nil end
        end
        for k in pairs(p.waveTraversals) do
            if not touched[k] then p.waveTraversals[k]=nil end
        end
        return nil
    end
    local wave,_,number=c.wave(t,lane)
    local hit=wave and math.abs(wave-along)<=3.2
    -- Detect movement through a whole crest between successive replicated poses.
    if previous and wave and wave<along-3.2 then
        local oldLane,oldAlong=c.locate(previous.x,previous.z)
        local distance,_,oldNumber=c.wave(previous.time,lane)
        hit=oldLane==lane and oldNumber==number and distance and distance>oldAlong+3.2
    end
    if hit and side<=19 and p.lastWave[lane]~=number then
        p.lastWave[lane]=number
        if jump>=c.JumpClearance then
            p.jumps+=1
            -- Clearing a wave with passengers raises the stakes, up to a cap so waiting never beats rescuing.
            local gain=math.min(#p.flock,c.DaringCap-p.daring)
            p.daring+=gain
            return "Leap",gain,#p.flock
        end
        if shield and shield() then return "Shield",1 end
        return "Wave",R.release(p,c,t,false)
    end
    return nil
end
-- In or above open water. Breakers still count. Touching the water soaks at a steady beat.
function R.swim(p,c,t,x,z,wet,jump,previous,shield,hits)
    local lane,along,side=c.locate(x,z)
    if along>c.Bank then
        local event,value,extra=R.breaker(p,c,t,lane,along,side,jump,previous,shield,hits)
        if event then return event,value,extra end
    end
    if wet and t>=(p.nextSoak or 0) then
        p.nextSoak=t+c.SoakEvery
        return "Soak"
    end
    return nil
end
function R.step(p,c,team,t,x,y,z,jump,previous,shield,hits)
    local lane,along,side=c.locate(x,z)
    local bank=if c.onBank then c.onBank(x,z) else x*x+z*z<=c.Bank^2
    if y<4.8 or not c.onPath(along,side,x,z) then
        local lost=R.release(p,c,t,false)
        return "Splash",lost
    end
    if bank then
        if #p.flock>0 and y<15 then
            local worth,gold=R.worth(p,c)
            local lanes={}
            for _,id in ipairs(p.flock) do
                local from=c.Spots[id].lane
                lanes[from]=(lanes[from] or 0)+1
            end
            local n=R.release(p,c,t,true)
            p.trip={n=n,gold=gold,lanes=lanes}
            local score=worth*(if t<team.untilTime then 2 else 1)
            p.points+=score
            team.count+=n
            if team.count>=c.Goal then
                team.count-=c.Goal
                team.untilTime=t+c.Boost
            end
            return "Home",n,score
        end
        return
    end
    local event,value,extra=R.breaker(p,c,t,lane,along,side,jump,previous,shield,hits)
    if event then return event,value,extra end
    if y>13 or R.full(p,c) then return end
    if c.nearby then
        for _,i in ipairs(c.nearby(c.Spots,x,z,c.Radius)) do
            local kind,shiny=R.capture(p,c,team,i)
            if kind then return "Found",kind,shiny end
        end
    else
        for i,s in ipairs(c.Spots) do
            if (s.x-x)^2+(s.z-z)^2<=c.Radius^2 then
                local kind,shiny=R.capture(p,c,team,i)
                if kind then return "Found",kind,shiny end
            end
        end
    end
    return
end
local function rankUp(p,c)
    local rank=c.rank(p.points)
    if rank>p.rank then
        p.rank=rank
        table.insert(p.news,{"Rank",rank})
    end
end
-- Orders and ranks. Call once for every event returned by step.
function R.progress(p,c,event,passengers)
    local o,lane=c.order(p.order)
    local add=0
    if event=="Leap" then
        if o.kind=="leap" and passengers>0 then add=1 end
    elseif event=="Home" then
        local trip=p.trip
        if o.kind=="flock" then add=if trip.n>=o.need then 1 else 0
        elseif o.kind=="rescue" then add=trip.n
        elseif o.kind=="gold" then add=trip.gold
        elseif o.kind=="lane" then add=trip.lanes[lane] or 0
        elseif o.kind=="piers" then
            local visited=0
            for _ in pairs(trip.lanes) do visited+=1 end
            add=if visited>=o.need then 1 else 0
        end
    end
    p.orderCount+=add
    if p.orderCount>=o.goal then
        p.points+=o.reward
        table.insert(p.news,{"Order",o.reward})
        R.skip(p)
    end
    rankUp(p,c)
end
function R.skip(p)
    p.order+=1
    p.orderCount=0
end
-- Two different players home within a few seconds, each with a real flock, both earn the same bonus. Each arrival pairs once.
-- Returns the partner so the server can refresh their screen.
function R.buddy(p,c,team,t,n)
    if n<c.BuddyFlock then return nil end
    local last=team.last
    if not last or last.p==p or t-last.t>c.BuddyWindow then
        team.last={p=p,t=t}
        return nil
    end
    team.last=nil
    for _,who in ipairs({p,last.p}) do
        who.points+=c.BuddyStars
        table.insert(who.news,{"Buddy",c.BuddyStars})
        rankUp(who,c)
    end
    return last.p
end
return R
