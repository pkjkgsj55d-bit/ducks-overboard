-- Pure state transitions. No clocks, remotes, Roblox objects or I/O.
local R = {}
function R.new()
    return {flock={}, taken={}, seen={}, total=0,best=0,points=0, lastWave={}, trim=1, jumps=0}
end
function R.setTrim(p,n)
    if n==1 or (n==2 and p.total>=5) or (n==3 and p.total>=20) then
        p.trim=n
        return true
    end
    return false
end
function R.release(p,c,t,success)
    local n=#p.flock
    for _,id in ipairs(p.flock) do
        p.taken[id]=if success then t+c.Refill else nil
        if success then p.seen[c.Spots[id].kind]=true end
    end
    table.clear(p.flock)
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
function R.validStep(last,x,y,z,t)
    if not (math.abs(x)<=125 and math.abs(z)<=125 and y>=-10 and y<=54) then return false end
    if not last then return x*x+z*z<=24^2 end
    local d=math.clamp(t-last.time,0,1)
    -- Small burst budget for batched character replication, not a per-frame allowance.
    local nextCredit=math.min(11,last.credit+d*26)-math.sqrt((last.x-x)^2+(last.z-z)^2)
    if nextCredit < 0 or math.abs(y-last.y)>12+70*d then return false end
    return true,nextCredit
end
function R.step(p,c,team,t,x,y,z,jump,previous,shield)
    local lane,along,side=c.locate(x,z)
    local r2=x*x+z*z
    local onPath=along<=23 or (along<=95 and side<=10) or
        (math.abs(along-55)<=11 and side<=19) or ((along-94)^2+side^2<=18^2)
    if y<4.8 or not onPath then
        local lost=R.release(p,c,t,false)
        return "Splash",lost
    end
    if r2<=c.Bank^2 then
        if #p.flock>0 and y<15 then
            local n=R.release(p,c,t,true)
            local score=(n*(n+1)/2)*(if t<team.untilTime then 2 else 1)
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
            return "Leap",1
        end
        if shield and shield() then return "Shield",1 end
        return "Wave",R.release(p,c,t,false)
    end
    if #p.flock>=c.Limit or y>13 then return end
    for i,s in ipairs(c.Spots) do
        if not p.taken[i] and (s.x-x)^2+(s.z-z)^2<=c.Radius^2 then
            p.taken[i]=math.huge
            table.insert(p.flock,i)
            return "Found",s.kind
        end
    end
    return
end
return R
