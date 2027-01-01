local C=require("../src/shared/Config")
local M=require("../src/shared/MapExpansionPolicy")
local L=M.RescueCells
assert(#C.Spots==423 and #L.FerryWalks==6)
-- Every point in the dedicated route, not merely its centerline, stays
-- outside every private pickup radius. The original challenge stays put.
for _,r in ipairs(L.FerryWalks) do
    for _,s in ipairs(C.Spots) do
        local dx=math.max(0,math.abs(s.x-r.x)-r.w/2)
        local dz=math.max(0,math.abs(s.z-r.z)-r.d/2)
        assert(dx*dx+dz*dz>C.Radius^2,"ferry boardwalk crosses pickup")
    end
end
local x,z=0,0
local distance=0
for _,p in ipairs(L.FerryWaypoints) do
    local length=math.sqrt((p.x-x)^2+(p.z-z)^2);distance+=length
    local steps=math.ceil(length*4)
    for i=0,steps do
        local a=i/steps;local qx=x+(p.x-x)*a;local qz=z+(p.z-z)*a
        assert(M.onWalkable("starter",qx,qz) and M.starterEnvelope(qx,qz))
        for _,s in ipairs(C.Spots) do assert((s.x-qx)^2+(s.z-qz)^2>C.Radius^2) end
    end
    x,z=p.x,p.z
end
assert(x==-4 and z==101 and not C.onBank(x,z))
assert(distance>145,"bypass must not shorten existing rescue trip")
assert(M.onLegacyStarter(0,55) and C.wave(12,1))
print("PASS dedicated pickup-free authored ferry route; all423 spots unchanged, longer path, original wave/receipt bank rules")

-- FirstTrail must use the new actual route rather than a radial turn over water.
local T=require("../src/shared/FirstTrail")
local function dry(points)
    for i=2,#points do
        local a,b=points[i-1],points[i]
        local n=math.max(1,math.ceil(math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2)*4))
        for j=0,n do
            local u=j/n;local x,z=a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u
            assert(M.onWalkable("starter",x,z),"guide leaves actual deck "..x..","..z)
        end
    end
end
for _,r in ipairs(L.FerryWalks) do
    for x=r.x-r.w/2,r.x+r.w/2,4 do
        for z=r.z-r.d/2,r.z+r.d/2,4 do
            if x*x+z*z>24^2 then
                dry(T.path(C,x,z,0,0,M));dry(T.path(C,x,z,0,-29,M))
            end
        end
    end
end
dry(T.path(C,-43,80,106,-182,M));dry(T.path(C,0,0,-43,80,M))
print("PASS ferry-only guide stays on actual boardwalk, then old bank/first duck/egg paths")
