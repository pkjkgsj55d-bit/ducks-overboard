-- Background islands as a pure height map. Scenery only: nothing here is reachable or collidable in play.
-- Heights are studs. The painted sea surface is at 3, piers at 6, and play ends at 125 from center.
local L = {Sea=3, Clear=150, Voxel=4, Floor=-8}
-- deg is the compass angle (0 is Poppy pier, 90 Honey). wide runs around the horizon, deep runs outward.
L.Islands = {
    -- Near islets, low and green
    {deg=54,r=236,wide=36,deep=26,h=20}, {deg=66,r=204,wide=30,deep=24,h=15}, {deg=92,r=190,wide=38,deep=27,h=23},
    {deg=124,r=520,wide=28,deep=24,h=14}, {deg=236,r=520,wide=36,deep=28,h=21}, {deg=268,r=194,wide=32,deep=24,h=16},
    {deg=293,r=194,wide=38,deep=28,h=24}, {deg=306,r=236,wide=30,deep=25,h=15},
    -- Middle islands, rolling hills with room for villages
    {deg=2,r=335,wide=104,deep=62,h=72,village=true}, {deg=48,r=322,wide=78,deep=54,h=52},
    {deg=90,r=475,wide=110,deep=64,h=82,village=true}, {deg=132,r=680,wide=82,deep=56,h=56},
    {deg=180,r=835,wide=106,deep=62,h=68,village=true}, {deg=228,r=680,wide=80,deep=54,h=54},
    {deg=270,r=475,wide=112,deep=66,h=86,village=true}, {deg=318,r=324,wide=78,deep=54,h=50},
    -- Distant ridges, softened by haze. Gaps keep an open horizon.
    {deg=26,r=520,wide=190,deep=72,h=128}, {deg=108,r=780,wide=205,deep=76,h=142},
    {deg=242,r=820,wide=185,deep=72,h=118}, {deg=298,r=530,wide=200,deep=76,h=136},
}
-- Scenic boats drift in the northern gulf; the former full circles would
-- send cosmetic boats through the new playable southern district.
L.Lanes = {385,405,425}
function L.boatAt(radius,phase)
    -- Clear east/west channels outside the expanded north plaza and old piers.
    local side=if radius>=395 and radius<=415 then -1 else 1
    local x,z=side*radius,75*math.sin(phase)
    return x,z,0,if math.cos(phase)>=0 then 1 else -1
end
-- Preserve all twenty authored terrain silhouettes and their named scenery,
-- moving their centers to the north gulf instead of overlapping the real
-- 3x rescue expanse. Hills, villages and prop indices stay stable.
local centers={{-300,-335},{-220,-380},{-120,-365},{120,-365},
    {220,-380},{300,-335},{-380,-250},{380,-250},
    {0,-600},{-420,-480},{540,-230},{875,-80},{0,-760},{-875,-80},
    {-540,-230},{420,-480},{0,-1000},{1100,-330},{-1100,-330},{-700,-760}}
for i,s in ipairs(L.Islands) do
    local at=centers[i]
    s.r=math.sqrt(at[1]^2+at[2]^2)
    s.deg=math.deg(math.atan2(at[1],-at[2]))
    local a = math.rad(s.deg)
    s.seed = i*17.31
    s.outX,s.outZ = math.sin(a),-math.cos(a)
    s.x,s.z = s.outX*s.r,s.outZ*s.r
end
local function smooth(t)
    t = math.clamp(t,0,1)
    return t*t*(3-2*t)
end
-- One island at one point. Returns nil outside its shore.
function L.sample(s,x: number,z: number): number?
    local dx,dz = x-s.x,z-s.z
    local out = dx*s.outX+dz*s.outZ
    local around = -dx*s.outZ+dz*s.outX
    local scale = math.min(s.wide,s.deep)
    -- Bend the coastline so no island is a clean oval.
    local warp = math.noise(x/scale*1.3,z/scale*1.3,s.seed)*0.42+math.noise(x/scale*3.1,z/scale*3.1,s.seed+5)*0.14
    local d = math.sqrt((out/s.deep)^2+(around/s.wide)^2)+warp
    if d >= 1.12 then return nil end
    local shore = smooth((1.12-d)/0.16)
    local inland = smooth((0.98-d)/0.95)
    local roll = 0.62+0.62*math.noise(x/scale*1.05+9,z/scale*1.05,s.seed+2)
        +0.26*math.noise(x/scale*2.4,z/scale*2.4+4,s.seed+3)+0.1*math.noise(x/scale*5.5,z/scale*5.5,s.seed+8)
    return L.Floor+(L.Sea+2.6-L.Floor)*shore+s.h*inland*math.clamp(roll,0.12,1.25)
end
function L.height(x: number,z: number): number
    local best = L.Floor
    for _,s in ipairs(L.Islands) do
        local reach = math.max(s.wide,s.deep)*1.7
        if math.abs(x-s.x)<reach and math.abs(z-s.z)<reach then
            best = math.max(best,L.sample(s,x,z) or L.Floor)
        end
    end
    return best
end
function L.slope(x,z)
    local e = 3
    return math.sqrt(((L.height(x+e,z)-L.height(x-e,z))/(2*e))^2+((L.height(x,z+e)-L.height(x,z-e))/(2*e))^2)
end
-- Terrain material name for a surface point
function L.cover(h,slope)
    if h < L.Sea+3.4 then return "Sand" end
    if slope > 1.55 or h > 112 then return "Rock" end
    if slope > 1.2 then return "Ground" end
    return if h > 34 then "LeafyGrass" else "Grass"
end
-- Voxel box around one island: minimum corner and voxel counts, aligned to the 4-stud grid.
function L.bounds(s)
    local reachX = 1.35*(math.abs(s.outX)*s.deep+math.abs(s.outZ)*s.wide)
    local reachZ = 1.35*(math.abs(s.outZ)*s.deep+math.abs(s.outX)*s.wide)
    local v = L.Voxel
    local x0,z0 = math.floor((s.x-reachX)/v)*v,math.floor((s.z-reachZ)/v)*v
    return x0,L.Floor,z0,math.ceil((s.x+reachX-x0)/v),math.ceil((s.h*1.3+L.Sea+6-L.Floor)/v),math.ceil((s.z+reachZ-z0)/v)
end
-- Deterministic scatter, the same on every client. Calls place(x,h,z,random) for spots that pass.
function L.scatter(s,count,seed,low,high,steep,place)
    local state = math.floor(seed*7919+s.seed*104729)%2147483647
    local function random()
        state = (state*48271)%2147483647
        return state/2147483647
    end
    local made = 0
    for _=1,count*8 do
        if made >= count then break end
        local a,q = random()*2*math.pi,math.sqrt(random())*0.92
        local around,out = math.cos(a)*q*s.wide,math.sin(a)*q*s.deep
        local x,z = s.x+out*s.outX-around*s.outZ,s.z+out*s.outZ+around*s.outX
        local h = L.height(x,z)
        if h >= low and h <= high and L.slope(x,z) <= steep then
            made += 1
            place(x,h,z,random)
        end
    end
    return made
end
return L
