-- Main 1 expansion layout: deterministic play-space positions, shared by
-- contact lookup and walking/bank policy. Python world generation mirrors
-- these constants and strict geometry fixtures verify every authored site.
local L={bankR=18,StarterCells={},OuterCells={},StarterBridges={},OuterBridges={}}
local starterTitles={"Bluebell Cliffs","Bluebell Reach","Bluebell Commons","Bluebell Quay",
    "Honey Commons","Honey Reach","Honey Cliffs","Honey Quay"}
local outerTitles={"Coral Anchorage","Coral Gardens","Coral Keys","Coral Shoals",
    "Sunken Anchorage","Sunken Gardens","Sunken Keys","Sunken Shoals"}
-- Keep all eight cell IDs and 47 site IDs in each block. Move only the
-- north-facing four into two adjoining playable coasts visible from spawn.
local starterAt={{-200,-100},{-300,58},{-100,-100},{-180,58},
    {100,-100},{180,58},{200,-100},{300,58}}
L.Vista=table.freeze({x=0,z=-164,w=500,d=36})
-- Inside corners where the vista meets the coasts, filled so a shortcut with ducks stays dry.
L.Corners=table.freeze({table.freeze({x=41,z=-139,w=18,d=16}),table.freeze({x=-46,z=-139,w=8,d=16})})
-- Pickup-free dry ferry approach outside the old Lilac rescue line.
-- Gate remains at (-5,101); no new bank, reward, or transit permission.
L.FerryWalks=table.freeze({
    table.freeze({x=-24,z=9,w=24,d=8}),
    table.freeze({x=-32,z=27,w=8,d=44}),
    table.freeze({x=-38,z=45,w=20,d=8}),
    table.freeze({x=-43,z=80,w=8,d=78}),
    table.freeze({x=-24,z=116,w=46,d=8}),
    table.freeze({x=-5,z=108.5,w=8,d=15}),
})
L.FerryWaypoints=table.freeze({
    table.freeze({x=-12,z=9}),table.freeze({x=-32,z=9}),
    table.freeze({x=-32,z=45}),table.freeze({x=-43,z=45}),
    table.freeze({x=-43,z=116}),table.freeze({x=-4,z=116}),
    table.freeze({x=-4,z=101}),
})

for i,at in ipairs(starterAt) do
    local x,z=at[1],at[2]
    table.insert(L.StarterCells,table.freeze({id="starter_rescue_"..i,title=starterTitles[i],
        x=x,z=z,w=100,d=100,near=z<0,lane=if x<0 then 4 else 2}))
end
for _,x in ipairs({-600,600}) do
    for _,z in ipairs({420,780,1140,1500}) do
        local i=#L.OuterCells+1
        table.insert(L.OuterCells,table.freeze({id="outer_rescue_"..i,title=outerTitles[i],
            x=x,z=z,r=175,lane=if x<0 then 4 else 2}))
    end
end
for _,side in ipairs({-1,1}) do
    table.insert(L.StarterBridges,table.freeze({x=side*227,z=0,w=246,d=24}))
    table.insert(L.StarterBridges,table.freeze({x=side*200,z=-25,w=36,d=54}))
    table.insert(L.OuterBridges,table.freeze({x=side*341,z=420,w=178,d=26}))
    for _,z in ipairs({600,960,1320}) do
        table.insert(L.OuterBridges,table.freeze({x=side*600,z=z,w=32,d=18}))
    end
end
-- Camel-case arrays for consistency with map topology; lowercase aliases
-- also allow geometry generators to enumerate the same immutable list.
L.starterBridges=L.StarterBridges;L.outerBridges=L.OuterBridges
local function rect(cell,x,z)
    return math.abs(x-cell.x)<=cell.w/2 and math.abs(z-cell.z)<=cell.d/2
end
local function disk(cell,x,z,r)
    return (x-cell.x)^2+(z-cell.z)^2<=r*r
end
function L.onVista(x,z)
    if rect(L.Vista,x,z) then return true end
    for _,c in ipairs(L.Corners) do if rect(c,x,z) then return true end end
    return false
end
function L.onFerryWalk(x,z)
    for _,d in ipairs(L.FerryWalks) do if rect(d,x,z) then return true end end
    return false
end
function L.starterDeck(x,z)
    if L.onVista(x,z) or L.onFerryWalk(x,z) then return true end
    for _,cell in ipairs(L.StarterCells) do if rect(cell,x,z) then return true end end
    for _,bridge in ipairs(L.StarterBridges) do if rect(bridge,x,z) then return true end end
    return false
end
function L.outerDeck(x,z)
    for _,cell in ipairs(L.OuterCells) do if disk(cell,x,z,cell.r) then return true end end
    for _,bridge in ipairs(L.OuterBridges) do if rect(bridge,x,z) then return true end end
    return false
end
function L.starterBank(x,z)
    for _,cell in ipairs(L.StarterCells) do if disk(cell,x,z,L.bankR) then return true,cell end end
    return false
end
function L.outerBank(x,z)
    for _,cell in ipairs(L.OuterCells) do if disk(cell,x,z,L.bankR) then return true,cell end end
    return false
end
-- Exactly 47 separated sites on each starter cell. Keep pickup footprints
-- clear of bank, both center axes, and the continuous east/west travel strip.
function L.starterSpots(cell)
    local out={}
    local quadrants={{-1,-1},{1,-1},{-1,1},{1,1}}
    for _,q in ipairs(quadrants) do
        local group={}
        for _,dx in ipairs(if cell.near then {14,24.5,35,45} else {14,24.5,35,45.5}) do
            for _,dz in ipairs({14,24.5,35,45.5}) do
                local x,z=cell.x+q[1]*dx,cell.z+q[2]*dz
                -- The entire vista deck is pickup-free, not just its centerline.
                -- Adjacent north cells also keep >9.4 studs between site centers.
                if dx*dx+dz*dz>23^2 and math.abs(z)>17 and (not cell.near or z>=-135) then
                    table.insert(group,{x=x,z=z})
                end
            end
        end
        -- Keep all eleven corridor-facing sites. On the two other
        -- quadrants choose thirteen and twelve sites deterministically.
        local keep=if #group==11 then 11 elseif q[1]<0 then 13 else 12
        for i=1,keep do
            local k=math.floor((i-1)*(#group-1)/(keep-1))+1
            table.insert(out,group[k])
        end
    end
    assert(#out==47)
    return out
end
-- 31 spots per outer cell, with broad distributed rings rather than a
-- clump at the bank. The same 31-site layout is rotated per local lane.
function L.outerSpots(cell)
    local out={}
    local offsets={{24,43},{43,24},{54,54},{24,95},{95,24},{81,81},{30,132},{132,30}}
    for _,q in ipairs({{-1,-1},{1,-1},{-1,1},{1,1}}) do
        for _,v in ipairs(offsets) do
            if #out<31 then table.insert(out,{x=cell.x+q[1]*v[1],z=cell.z+q[2]*v[2]}) end
        end
    end
    return out
end
table.freeze(L.StarterCells);table.freeze(L.OuterCells)
table.freeze(L.StarterBridges);table.freeze(L.OuterBridges)
return table.freeze(L)
