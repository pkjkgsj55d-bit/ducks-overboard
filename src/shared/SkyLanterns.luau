-- Paper lanterns for everyone who helped meet the crew's rescue goal. Pure rules, no Roblox objects.
local S={}
S.Life=26            -- seconds from the first lantern to the last one fading
S.Named=12           -- most names in one release
S.Extra=6            -- plain lanterns that rise between the named ones
-- base remembers each player's rescues when the last goal was met. Someone new starts from now.
function S.see(base,id,saved)
    if type(saved)=="number" and base[id]==nil then base[id]=saved end
end
-- Who rescued something since the last goal, biggest helper first. Starts the next count.
function S.helpers(base,crew)
    local list={}
    for _,who in ipairs(crew) do
        local saved=who.saved
        if type(saved)=="number" then
            local gain=saved-(base[who.id] or saved)
            if gain>0 then table.insert(list,{id=who.id,name=who.name,gain=gain}) end
            base[who.id]=saved
        end
    end
    table.sort(list,function(a,b) if a.gain~=b.gain then return a.gain>b.gain end return a.id<b.id end)
    while #list>S.Named do table.remove(list) end
    return list
end
-- Where lantern i of n is, this many seconds after the goal. Height is above the deck. Nil before it lifts off and once it is gone.
function S.place(i,n,age)
    local a=age-(i-1)*.3
    local life=S.Life-(i-1)*.3
    if a<0 or age>=S.Life then return nil end
    -- Lift off from the rim, between the pier entrances first, and drift slowly out to sea.
    local turn=(i-.5)/n*2*math.pi+.012*a
    local r=18.5+1.05*a
    local up=1.2+2.9*a*math.min(1,.35+a/6)
    local sway=.7*math.sin(a*.9+i*1.7)*math.min(1,a/3)
    local fade=math.clamp((a-(life-5))/5,0,1)
    return {x=r*math.sin(turn)+sway*math.cos(turn),y=up,z=-r*math.cos(turn)+sway*math.sin(turn),turn=turn,fade=fade,tilt=.07*math.sin(a*1.1+i)}
end
return table.freeze(S)
