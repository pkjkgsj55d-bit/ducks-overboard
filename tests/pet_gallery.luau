local G=require("../src/shared/PetGallery")
local M=require("../src/shared/MapExpansionPolicy")
local C=require("../src/shared/Config")
local T=require("../src/shared/FirstTrail")
local function distance(p,a,b)
    local dx,dz=b[1]-a[1],b[2]-a[2]
    local len=dx*dx+dz*dz
    local q=if len>0 then math.clamp(((p.x-a[1])*dx+(p.z-a[2])*dz)/len,0,1) else 0
    return math.sqrt((p.x-a[1]-dx*q)^2+(p.z-a[2]-dz*q)^2)
end
local minSpacing,minRoute=math.huge,math.huge
local paths={}
local function path(x,z,tx,tz)
    table.insert(paths,T.path(C,x,z,tx,tz,M))
end
-- Every possible first rescued duck, return, and each egg, plus the
-- actual plaza-to-west gate and safe bridge route. No path is rewritten.
for _,s in ipairs(C.Spots) do
    path(M.Hub.spawn.x,M.Hub.spawn.z,s.x,s.z)
    path(s.x,s.z,0,0)
end
for _,egg in ipairs({{106,-182},{106,-202}}) do
    path(M.Hub.spawn.x,M.Hub.spawn.z,egg[1],egg[2])
    path(0,0,egg[1],egg[2])
end
for _,g in ipairs(M.Gates) do
    if g.from=="starter" then path(M.Hub.spawn.x,M.Hub.spawn.z,g.x,g.z);path(0,0,g.x,g.z) end
end
for i,a in ipairs(G.Spots) do
    for k=0,31 do
        local theta=k*math.pi/16
        assert(M.hubDistrict(a.x+G.PlinthRadius*math.cos(theta),a.z+G.PlinthRadius*math.sin(theta))=="spawn","stand on wrong district")
    end
    for j=i+1,#G.Spots do
        local b=G.Spots[j];minSpacing=math.min(minSpacing,math.sqrt((a.x-b.x)^2+(a.z-b.z)^2)-2*G.PlinthRadius)
    end
    for _,points in ipairs(paths) do
        for j=2,#points do minRoute=math.min(minRoute,distance(a,points[j-1],points[j])-G.PlinthRadius) end
    end
end
assert(G.PetRadius<G.PlinthRadius and minSpacing>1 and minRoute>8)
assert(G.AnimateMost==3 and G.AnimateNear<G.Near)
assert(table.concat(G.order(7,{9,3,7,1,3}),",")=="7,1,3,9")
assert(G.label("Ann","Moon Gull","Gold","crimson",false)=="Ann's companion\nCrimson Gold Moon Gull")
assert(G.label("Ann","Moon Gull","Normal","Normal",true)=="Your companion\nMoon Gull")
print("PASS gallery 32 footprint rays / all first and return routes",#paths,"min gap",minSpacing,"min route edge",minRoute)
