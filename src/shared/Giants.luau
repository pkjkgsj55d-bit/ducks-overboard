-- Visual-only offshore landmarks. Later-world positions exclude actual walkable islands and routes.
local function giant(o) return table.freeze(o) end
return table.freeze({
 stormglass=giant({x=1815,z=1065,size=56,body="8FB2FF",wing="6C7BEA",beak="FFD36B",trim="BFF6FF",hat="crystals",glass=true}),
 embervault=giant({x=4945,z=1055,size=60,body="E9784A",wing="B84A38",beak="FFD36B",trim="FFB347",hat="crown"}),
 aurora=giant({x=7746,z=1046,size=64,body="F1FAFF",wing="BFE6F5",beak="FFB36B",trim="8CFFE0",hat="ribbons"}),
})