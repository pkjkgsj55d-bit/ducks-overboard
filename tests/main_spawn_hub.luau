local M=require("../src/shared/MapExpansionPolicy")
local C=require("../src/shared/Config")
local T=require("../src/shared/FirstTrail")
local L=require("../src/shared/Landscape")
local H=M.Hub
assert(math.pi*H.spawn.r^2/(math.pi*24^2)>4.6)
assert(M.firstStarterSupport(H.spawn.x,H.spawn.z) and M.firstStarterSupport(0,0))
assert(not M.firstStarterSupport(H.eggs.x,H.eggs.z) and not M.firstStarterSupport(H.portals.x,H.portals.z))
assert(not M.starterEnvelope(366,0) and not M.starterEnvelope(0,126))
assert(M.starterEnvelope(350,108) and not M.starterEnvelope(365,121))
assert(not M.firstStarterSupport(180,58) and not M.firstStarterSupport(-300,-58))
assert(M.starterEnvelope(134,-192) and M.starterEnvelope(0,-244))
assert(not M.onStarter(0,-255) and not M.onStarter(0,-125) and not M.onStarter(32,-130))
assert(not M.onStarter(106,-145) and M.onVista(0,-170) and M.onStarter(144,-175) and not M.onStarter(240,-175))
assert(not M.firstStarterSupport(100,-100) and not M.firstStarterSupport(-100,-100))
local count=0
for x=-250,250,2 do for z=-244,-106,2 do
    if M.hubDistrict(x,z) then
        count+=1
        assert(M.starterEnvelope(x,z))
        assert(L.height(x,z)==L.Floor,"scene terrain intrudes new hub at "..x..","..z.." height "..L.height(x,z))
    end
end end
print("PASS open water / exact hub movement footprint",count)
local function assertPath(x,z,tx,tz)
    local points=T.path(C,x,z,tx,tz,M)
    for i=2,#points do
        local a,b=points[i-1],points[i]
        local d=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
        for k=0,math.max(1,math.ceil(d/.25)) do
            local u=k/math.max(1,math.ceil(d/.25))
            local px,pz=a[1]+(b[1]-a[1])*u,a[2]+(b[2]-a[2])*u
            assert(M.onStarter(px,pz),"guide crosses water "..px..","..pz)
        end
    end
end
local samples={{0,-192},{13,-215},{-32,-113},{-32,-145},{106,-182},{124,-192},{-110,-192},{-126,-191},{0,0},{0,-95},{0,71},{55,14},{-20,-20},{-140,-164},{140,-164},{0,94},{94,0},{-94,0}}
for _,a in ipairs(samples) do for _,b in ipairs(samples) do assertPath(a[1],a[2],b[1],b[2]) end end
print("PASS all",(#samples)^2,"sampled district-to-district and rescue waypoint trails stay on actual policy deck")
assert(M.onHubSafe(-32,-113) and not M.onHubSafe(0,-108))
-- The actual travel spine avoids all gameplay pickup circles. This also
-- executes with the separately expanded spot catalog when merged.
local function free(x,z)
    for _,spot in ipairs(C.Spots) do assert((x-spot.x)^2+(z-spot.z)^2>C.Radius^2,"bank-to-hub accidentally captures duck") end
end
for z=-162,-20,.25 do free(-32,z) end
for x=-32,-8,.25 do free(x,-20) end
for i=0,80 do local t=i/80;free(-8*t,-20*t) end
for x=-150,150,1 do for _,z in ipairs({-182,-164,-146}) do free(x,z) end end
for _,c in ipairs(M.RescueCells.StarterCells) do assert(not M.onStarter(c.x,c.z)) end
print("PASS new physical bank-to-hub route and wide Vista cannot accidentally collect a duck")
