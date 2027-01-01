-- Firefly Glade: friends on Harbor Exchange catch fireflies together. Every level asks for a few more in the same time. Pure rules.
local F={}
F.Center=table.freeze({x=0,z=420})            -- the middle of Harbor Exchange; the scene checks it against the map
F.Pad=table.freeze({x=22,z=442,r=3.6})
local dx,dz=F.Pad.x-F.Center.x,F.Pad.z-F.Center.z
local len=math.sqrt(dx*dx+dz*dz)
F.Jar=table.freeze({x=F.Pad.x+dx/len*5.6,z=F.Pad.z+dz/len*5.6,r=1.7})
F.Gather=6           -- seconds friends have to step on the pad together
F.Time=20            -- seconds for every level
F.Reach=3.2          -- how close to a firefly counts as catching it
F.Leave=56           -- farther from the middle than this leaves the team
F.Most=7             -- fireflies out at once, at most
-- Two loose rings of places, clear of the bank, the pad and the ferry gate.
local spots={}
for _,ring in ipairs({{7,25,14},{11,37,4}}) do
    for i=1,ring[1] do
        local a=math.rad(ring[3]+360*i/ring[1])
        local x,z=F.Center.x+ring[2]*math.cos(a),F.Center.z+ring[2]*math.sin(a)
        if (x-F.Pad.x)^2+(z-F.Pad.z)^2>8^2 and (x+22)^2+(z-F.Center.z)^2>10^2 then table.insert(spots,table.freeze({x=x,z=z})) end
    end
end
F.Spots=table.freeze(spots)
-- Clear the original game pad, jar and catch rings of surrounding nature.
-- Caller gap includes the body's motion/size, not pickup authority.
function F.artClear(x,z,gap)
    if (x-F.Pad.x)^2+(z-F.Pad.z)^2<(6+gap)^2
        or (x-F.Jar.x)^2+(z-F.Jar.z)^2<(F.Jar.r+1+gap)^2 then return false end
    for _,s in ipairs(F.Spots) do
        if (s.x-x)^2+(s.z-z)^2<(4+gap)^2 then return false end
    end
    return true
end
function F.flyerClear(x,z)
    if not F.artClear(x,z,3) then return false end
    for _,s in ipairs(F.Spots) do if (s.x-x)^2+(s.z-z)^2<6.6^2 then return false end end
    return true
end
function F.onPad(x,z) return (x-F.Pad.x)^2+(z-F.Pad.z)^2<=F.Pad.r^2 end
function F.away(x,z) return (x-F.Center.x)^2+(z-F.Center.z)^2>F.Leave^2 end
function F.out(size) return math.min(2+size,F.Most) end
function F.need(level,size) return math.ceil((4+2*level)*(1+.6*(size-1))) end
-- pick(n) returns a whole number from 1 to n.
local function add(g,pick,x,z)
    local free={}
    for i,s in ipairs(F.Spots) do
        if not g.flies[i] and (not x or (s.x-x)^2+(s.z-z)^2>12^2) then table.insert(free,i) end
    end
    if #free>0 then g.flies[free[pick(#free)]]=true end
end
function F.new(size,t,pick)
    local g={level=1,caught=0,size=size,ends=t+F.Time,flies={}}
    for _=1,F.out(size) do add(g,pick) end
    return g
end
-- One player at an accepted place on the ground. Returns "catch", or "level" when that finished the level.
function F.touch(g,x,z,t,pick)
    if t>=g.ends then return nil end
    for i in pairs(g.flies) do
        local s=F.Spots[i]
        if (s.x-x)^2+(s.z-z)^2<=F.Reach^2 then
            g.flies[i]=nil
            add(g,pick,x,z)
            g.caught+=1
            if g.caught<F.need(g.level,g.size) then return "catch" end
            g.level+=1
            g.caught=0
            g.ends=t+F.Time
            return "level"
        end
    end
    return nil
end
-- The places in use, as text for an attribute, and back again.
function F.pack(flies)
    local list={}
    for i in pairs(flies) do table.insert(list,i) end
    table.sort(list)
    return table.concat(list,",")
end
function F.unpack(text)
    local flies={}
    for n in string.gmatch(text,"%d+") do local i=tonumber(n) if i and F.Spots[i] then flies[i]=true end end
    return flies
end
return table.freeze(F)
