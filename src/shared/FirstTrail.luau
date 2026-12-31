-- Chooses where a brand-new player's trail leads: the calmest nearby duckling, then home, then the first egg. Pure rules.
local T={}
T.Mouth=22           -- where a pier leaves the round deck
T.Home=14            -- well inside the bank ring
-- Seconds until a wave reaches this point on a pier.
local function calm(C,t,lane,along)
    local dist,eta=C.wave(t,lane)
    if dist and dist+3>along then return (dist-along)/C.WaveSpeed end
    return (eta or 0)+(115-along)/C.WaveSpeed
end
-- Seconds to spare when walking there now. Below 1, a wave would probably get there first.
function T.spare(C,i,t,x,z)
    local lane,out=C.locate(C.Spots[i].x,C.Spots[i].z)
    local _,along=C.locate(x,z)
    local travel=if along<=T.Mouth then out else math.abs(out-along)
    -- A wave that already passed the duckling is still between it and the player.
    local dist=C.wave(t,lane)
    if dist and dist<=out and (along<=T.Mouth or along<dist+4) then return 0 end
    return calm(C,t,lane,out)-travel/20
end
-- taken: one character per spot, "0" when a duckling waits there. From the round deck any pier is fine;
-- out on a pier the trail stays on that pier.
function T.pick(C,taken,t,x,z)
    local lane,along=C.locate(x,z)
    local best,score=nil,-math.huge
    for i,spot in ipairs(C.Spots) do
        local spotLane,out,side=C.locate(spot.x,spot.z)
        if string.sub(taken,i,i)=="0" and side<1 and out<=75 and (along<=T.Mouth or lane==spotLane) then
            local travel=if along<=T.Mouth then out else math.abs(out-along)
            -- Getting there before the next wave matters most, then time to spare, then a short walk.
            local spare=T.spare(C,i,t,x,z)
            local s=(if spare>1 then 100 else 0)+math.min(spare,12)-travel/6
            if s>score then best,score=i,s end
        end
    end
    return best
end
-- Points to walk through, in order, ending at the target.
function T.path(C,x,z,tx,tz)
    local lane,along,side=C.locate(x,z)
    local toLane,toAlong,toSide=C.locate(tx,tz)
    local d,to=C.Lanes[lane],C.Lanes[toLane]
    local points={{x,z}}
    if along>T.Mouth and side>7 then table.insert(points,{d.x*along,d.z*along}) end
    if along>T.Mouth and (lane~=toLane or toAlong<T.Mouth) then table.insert(points,{d.x*T.Mouth,d.z*T.Mouth}) end
    if toAlong>T.Mouth and (along<=T.Mouth or lane~=toLane) then table.insert(points,{to.x*T.Mouth,to.z*T.Mouth}) end
    if toAlong>T.Mouth and toSide>7 then table.insert(points,{to.x*toAlong,to.z*toAlong}) end
    table.insert(points,{tx,tz})
    return points
end
-- Closest point on the bank ring, for the way home.
function T.home(C,x,z)
    local lane=C.locate(x,z)
    return C.Lanes[lane].x*T.Home,C.Lanes[lane].z*T.Home
end
-- Evenly spaced marks along the path: {x,z,dx,dz}. offset slides them forward, start keeps them clear of the player's feet.
function T.marks(points,start,gap,offset,most)
    local out={}
    local at=start+offset%gap
    local walked=0
    for i=2,#points do
        local a,b=points[i-1],points[i]
        local dx,dz=b[1]-a[1],b[2]-a[2]
        local long=math.sqrt(dx*dx+dz*dz)
        while long>0 and at<=walked+long and #out<most do
            local s=(at-walked)/long
            table.insert(out,{a[1]+dx*s,a[2]+dz*s,dx/long,dz/long})
            at+=gap
        end
        walked+=long
    end
    return out
end
return table.freeze(T)
