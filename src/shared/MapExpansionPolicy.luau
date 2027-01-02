-- Geometry topology and future server authority contract. Pure Luau.
-- Prototype: portal transitions and huge-wave damage deliberately NOT wired.
--!nolint UnknownGlobal
local scriptRef=getfenv().script
local Cells=if scriptRef then require(scriptRef.Parent.RescueCellLayout) else require("./RescueCellLayout")
local M={}
M.RescueCells=Cells
M.Vista=Cells.Vista
M.onVista=Cells.onVista
function M.starterCell(x,z)
    -- Legacy cell catalog IDs survive, but none of the retired field regions
    -- is an active support or bank. No false dry authority over water.
    return nil
end
function M.outerCell(x,z)
    for _,p in ipairs(Cells.OuterCells) do
        if (x-p.x)^2+(z-p.z)^2<=p.r*p.r then return p end
    end
    return nil
end
M.PortalsWired=false
M.HazardsWired=false
M.Floor=6
M.WaterTop=3
-- A continuous physical Main1. Optional ferry remains fast travel.
M.Link=table.freeze({startZ=106,seamZ=124,endZ=180,halfWidth=8,plazaZ=150,plazaR=22})
-- Safe main-spawn district, physically part of starter tenancy. The old
-- lighthouse bank / rescue routes remain the game district, not the spawn.
M.Hub=table.freeze({
    spawn=table.freeze({x=0,z=-192,r=52}),
    eggs=table.freeze({x=106,z=-192,r=29}),
    portals=table.freeze({x=-106,z=-192,r=29}),
    bridges=table.freeze({
        table.freeze({x=63,z=-192,w=34,d=20}),
        table.freeze({x=-63,z=-192,w=34,d=20}),
        table.freeze({x=-32,z=-91,w=20,d=142}),
        table.freeze({x=-25,z=-20,w=34,d=20}),
    }),
    rescueEntry=table.freeze({x=-8,z=-20}),
    travelCorner=table.freeze({x=-32,z=-20}),
    travelMouth=table.freeze({x=-32,z=-162}),
})
M.StarterBounds=table.freeze({minX=-350,maxX=350,minZ=-244,maxZ=M.Link.seamZ})
M.StarterMovementBounds=table.freeze({minX=-365,maxX=365,minZ=-265,maxZ=125})
function M.starterEnvelope(x,z)
    -- Preserve the entire old playable movement envelope and extend only
    -- northward for the connected spawn/pavilions. No widened south/outer bypass.
    return (math.abs(x)<=125 and z>=-125 and z<=125)
        or (math.abs(x)<=150 and z>=-265 and z<=-125)
        or (math.abs(x)<=365 and math.abs(z)<=120)
        or (math.abs(x)<=266 and z>=-198 and z<=-45) -- leaves room to fall off the long north edge and wade
end
local function disk(p,x,z) return (x-p.x)^2+(z-p.z)^2<=p.r*p.r end
function M.hubDistrict(x,z)
    if type(x)~="number" or type(z)~="number" or x~=x or z~=z or math.abs(x)>1e6 or math.abs(z)>1e6 then return nil end
    local H=M.Hub
    -- Travel spine must retain identity where its mouth overlaps the plaza.
    for i=3,4 do
        local b=H.bridges[i]
        if math.abs(x-b.x)<=b.w/2 and math.abs(z-b.z)<=b.d/2 then return "rescue" end
    end
    if Cells.onVista(x,z) and z> -182 then return "vista" end
    if disk(H.spawn,x,z) then return "spawn" end
    if disk(H.eggs,x,z) then return "eggs" end
    if disk(H.portals,x,z) then return "portals" end
    for i,b in ipairs(H.bridges) do
        if math.abs(x-b.x)<=b.w/2 and math.abs(z-b.z)<=b.d/2 then
            return ({"eggs","portals","rescue","rescue"})[i]
        end
    end
    return nil
end
function M.onLegacyStarter(x,z)
    local along,side=math.max(math.abs(x),math.abs(z)),math.min(math.abs(x),math.abs(z))
    return M.onLink("starter",x,z) or x*x+z*z<=24*24 or (along>=21 and along<=92 and side<=9)
        or (along>=45 and along<=65 and side<=18) or (along-94)^2+side^2<=17^2
end
-- Overlapping shore still receives the original wave/capture logic.
function M.onHubSafe(x,z)
    local d=M.hubDistrict(x,z)
    -- Separate dry transit spine is safe even at the intentional bank-side
    -- overlap. The original bank itself always retains banking semantics.
    if d=="rescue" and x*x+z*z>18^2 then return true end
    return d~=nil and not M.onLegacyStarter(x,z)
end
function M.firstStarterSupport(x,z)
    -- Fresh Roblox spawn, or existing authoritative bank/transit recovery.
    -- Never an entire wing/portal or arbitrary expanded region.
    return x*x+z*z<=24^2 or x*x+(z-M.Hub.spawn.z)^2<=12^2
end
function M.linkSide(x,z)
    if type(x)~="number" or type(z)~="number" or x~=x or z~=z
        or math.abs(x)>M.Link.halfWidth or z<M.Link.startZ or z>M.Link.endZ then return nil end
    return if z<M.Link.seamZ then "starter" else "outer"
end
function M.onLink(zone,x,z)
    if type(x)~="number" or type(z)~="number" or x~=x or z~=z then return false end
    if zone=="starter" then
        return math.abs(x)<=M.Link.halfWidth and z>=M.Link.startZ and z<=M.Link.seamZ
    elseif zone=="outer" then
        return (math.abs(x)<=M.Link.halfWidth and z>=M.Link.seamZ and z<=M.Link.endZ)
            or x*x+(z-M.Link.plazaZ)^2<=M.Link.plazaR^2
    end
    return false
end
local function finite(x)
    return type(x)=="number" and x==x and math.abs(x)<1e7
end
local dirs={
    {name="north",dx=0,dz=-1},{name="east",dx=1,dz=0},
    {name="south",dx=0,dz=1},{name="west",dx=-1,dz=0},
}
local function island(id,title,x,z,r,palette,route)
    return table.freeze({id=id,title=title,x=x,z=z,r=r,palette=palette,route=route})
end
local function bridge(id,cx,cz,dir,start,finish,w)
    return table.freeze({id=id,x=cx+dir.dx*(start+finish)/2,z=cz+dir.dz*(start+finish)/2,
        w=if dir.dx==0 then w else finish-start,d=if dir.dz==0 then w else finish-start,dx=dir.dx,dz=dir.dz})
end
local outer={
    id="outer",title="Outer Harbor",x=0,z=420,
    sea={minX=-810,maxX=810,minZ=120,maxZ=1710},
    bounds={minX=-775,maxX=775,minZ=M.Link.seamZ,maxZ=1675},
    spawn={x=0,z=420},islands={},bridges={},routes={},
}
table.insert(outer.islands,island("outer_hub","Harbor Exchange",outer.x,outer.z,52,"harbor",0))
local names={"Coral Watch","Sunken Market","Mangrove Reach","Moon Bay"}
local palettes={"coral","market","mangrove","moon"}
for i,dir in ipairs(dirs) do
    local x,z=outer.x+dir.dx*175,outer.z+dir.dz*175
    table.insert(outer.islands,island("outer_"..dir.name,names[i],x,z,82,palettes[i],i))
    table.insert(outer.bridges,bridge("outer_bridge_"..i,outer.x,outer.z,dir,50,98,26))
    table.insert(outer.routes,table.freeze({dx=dir.dx,dz=dir.dz,span=104,start=270,finish=58}))
end
-- Append connected local-bank rescue districts; legacy hub, island and
-- route indices remain identical. Their local banks use actual center discs.
for i,p in ipairs(Cells.OuterCells) do
    table.insert(outer.islands,island(p.id,p.title,p.x,p.z,p.r,if i<=4 then "coral" else "market",0))
end
for i,b in ipairs(Cells.OuterBridges) do
    table.insert(outer.bridges,table.freeze({id="outer_rescue_link_"..i,x=b.x,z=b.z,w=b.w,d=b.d,
        dx=if b.z==420 then 1 else 0,dz=if b.z==420 then 0 else 1}))
end
local storm={
    id="stormglass",title="Stormglass Citadel",x=1680,z=1200,
    sea={minX=1280,maxX=2080,minZ=880,maxZ=1580},
    bounds={minX=1445,maxX=1915,minZ=957,maxZ=1296},
    spawn={x=1680,z=1200},islands={},bridges={},routes={},
}
table.insert(storm.islands,island("storm_hub","Obsidian Citadel",1680,1200,96,"storm",0))
for i,index in ipairs({1,2,4}) do
    local d=dirs[index]
    local distance=if index==1 then 175 else 170
    local r=if index==1 then 68 else 65
    local title=({"Thunder Observatory","Glass Reef","Eclipse Bastion"})[i]
    table.insert(storm.islands,island("storm_"..d.name,title,storm.x+d.dx*distance,storm.z+d.dz*distance,r,"storm",i))
    table.insert(storm.bridges,bridge("storm_bridge_"..i,storm.x,storm.z,d,93,distance-r+5,32))
    table.insert(storm.routes,table.freeze({dx=d.dx,dz=d.dz,span=80,start=255,finish=103}))
end
-- Later districts are physically separate with three supported rescue lanes.
local function later(id,title,x,z,palette,hubTitle,routeTitles,spacing,radius)
    local zone={id=id,title=title,x=x,z=z,
        sea={minX=x-380,maxX=x+380,minZ=z-340,maxZ=z+340},
        bounds={minX=x-spacing-radius,maxX=x+spacing+radius,minZ=z-spacing-radius,maxZ=z+98},
        spawn={x=x,z=z},islands={},bridges={},routes={}}
    table.insert(zone.islands,island(id.."_hub",hubTitle,x,z,96,palette,0))
    for i,index in ipairs({1,2,4}) do
        local d=dirs[index]
        table.insert(zone.islands,island(id.."_"..d.name,routeTitles[i],x+d.dx*spacing,z+d.dz*spacing,radius,palette,i))
        table.insert(zone.bridges,bridge(id.."_bridge_"..i,x,z,d,93,spacing-radius+6,32))
        table.insert(zone.routes,table.freeze({dx=d.dx,dz=d.dz,span=80,start=spacing+radius,finish=103}))
    end
    return zone
end
local ember=later("embervault","Embervault Foundry",4800,1200,"ember","Sunforge Exchange",
    {"Crimson Crucible","Cinder Crown","Molten Monolith"},186,72)
local aurora=later("aurora","Aurora Sanctuary",7900,1200,"aurora","Prismatic Exchange",
    {"Northlight Garden","Starfall Spire","Glacier Grove"},205,78)
M.ZoneOrder=table.freeze({"outer","stormglass","embervault","aurora"})
M.StageOrder=table.freeze({"starter","stormglass","embervault","aurora"})
for _,zone in ipairs({outer,storm,ember,aurora}) do
    table.freeze(zone.islands); table.freeze(zone.bridges); table.freeze(zone.routes)
    table.freeze(zone.sea); table.freeze(zone.bounds); table.freeze(zone.spawn); table.freeze(zone)
end
M.Zones=table.freeze({outer=outer,stormglass=storm,embervault=ember,aurora=aurora})
-- Primary free ferry is on the existing spawn plaza; the south ferry and
-- physical boardwalk stay optional. Only the return ferry receipt lands near
-- the eggs; all unrelated arrival/recovery points stay unchanged.
M.Ferry=table.freeze({
    PlazaGateId="main1_ferry_plaza",PlazaX=6,PlazaZ=-166,
    SouthGateId="main1_ferry",SouthX=-5,SouthZ=101,
    ReturnGateId="outer_ferry_back",ReturnX=-22,ReturnZ=outer.z,
    PlazaArrival=table.freeze({x=10,z=-192}),
})
local ferryDX,ferryDZ=M.Ferry.PlazaX-M.Hub.spawn.x,M.Ferry.PlazaZ-M.Hub.spawn.z
local ferryDistance=math.sqrt(ferryDX^2+ferryDZ^2)
M.Gates=table.freeze({
    table.freeze({id="main2_gate",from="starter",to="stormglass",x=-110,z=-192,nx=1,nz=0,
        width=24,height=28,walkthrough=true,requiresEarnedUnlock=true,title="STORMGLASS GATE"}),
    table.freeze({id=M.Ferry.PlazaGateId,from="starter",to="outer",x=M.Ferry.PlazaX,z=M.Ferry.PlazaZ,nx=ferryDX/ferryDistance,nz=ferryDZ/ferryDistance,
        width=12,height=14,requiresEarnedUnlock=false,title="FREE FERRY TO OUTER"}),
    table.freeze({id=M.Ferry.SouthGateId,from="starter",to="outer",x=M.Ferry.SouthX,z=M.Ferry.SouthZ,nx=0,nz=1,
        width=12,height=12,requiresEarnedUnlock=false,title="SOUTH FERRY / OPTIONAL"}),
    table.freeze({id=M.Ferry.ReturnGateId,from="outer",to="starter",x=M.Ferry.ReturnX,z=M.Ferry.ReturnZ,nx=-1,nz=0,
        width=14,height=14,requiresEarnedUnlock=false,title="FREE RETURN TO EGG MARKET"}),
    table.freeze({id="storm_return",from="stormglass",to="starter",x=1680,z=1228,nx=0,nz=1,
        width=36,height=34,walkthrough=true,requiresEarnedUnlock=false,title="RETURN TO HARBOR"}),
    table.freeze({id="ember_gate",from="stormglass",to="embervault",x=1718,z=1236,nx=0,nz=1,width=24,height=28,walkthrough=true,requiresEarnedUnlock=true,title="EMBERVAULT GATE"}),
    table.freeze({id="ember_return",from="embervault",to="stormglass",x=4762,z=1236,nx=0,nz=1,width=24,height=28,walkthrough=true,requiresEarnedUnlock=false,title="RETURN TO STORMGLASS"}),
    table.freeze({id="aurora_gate",from="embervault",to="aurora",x=4838,z=1236,nx=0,nz=1,width=24,height=28,walkthrough=true,requiresEarnedUnlock=true,title="AURORA GATE"}),
    table.freeze({id="aurora_return",from="aurora",to="embervault",x=7862,z=1236,nx=0,nz=1,width=24,height=28,walkthrough=true,requiresEarnedUnlock=false,title="RETURN TO EMBERVAULT"}),
})
M.StarterArrival=table.freeze({x=0,z=0})
M.WaveClasses=table.freeze({
    table.freeze({id="giant",height=14,clearance=14,speed=22,color="49B6D5"}),
    table.freeze({id="breaker",height=24,clearance=24,speed=28,color="409DCB"}),
    table.freeze({id="tsunami",height=38,clearance=38,speed=34,color="727FEB"}),
})
M.WaveBand=6.4
M.WavePeriod=64
local function inBounds(bounds,x,z)
    return x>=bounds.minX and x<=bounds.maxX and z>=bounds.minZ and z<=bounds.maxZ
end
function M.onStarter(x,z)
    if not(finite(x) and finite(z)) then return false end
    return M.onLegacyStarter(x,z) or M.hubDistrict(x,z)~=nil or Cells.starterDeck(x,z)
end
function M.onWalkable(zoneId,x,z)
    if zoneId=="starter" then return M.onStarter(x,z) end
    local zone=M.Zones[zoneId]
    if not zone or not(finite(x) and finite(z)) or not inBounds(zone.bounds,x,z) then return false end
    if M.onLink(zoneId,x,z) then return true end
    for _,p in ipairs(zone.islands) do
        if (x-p.x)^2+(z-p.z)^2<=p.r*p.r then return true end
    end
    for _,b in ipairs(zone.bridges) do
        if math.abs(x-b.x)<=b.w/2 and math.abs(z-b.z)<=b.d/2 then return true end
    end
    return false
end
-- Fixed small foot-footprint margin. This is only a geometric prefilter:
-- the server must raycast actual same-zone collision at the chosen offset.
-- Ordinary map bounds, sites, gates and bank checks remain center-based.
M.FootOffsets=table.freeze({
    table.freeze({x=.75,z=0}),table.freeze({x=-.75,z=0}),
    table.freeze({x=0,z=.75}),table.freeze({x=0,z=-.75}),
    table.freeze({x=.53,z=.53}),table.freeze({x=-.53,z=.53}),
    table.freeze({x=.53,z=-.53}),table.freeze({x=-.53,z=-.53}),
})
function M.onFooting(zone,x,z)
    if M.onWalkable(zone,x,z) then return true end
    if not(finite(x) and finite(z)) then return false end
    for _,o in ipairs(M.FootOffsets) do
        if M.onWalkable(zone,x+o.x,z+o.z) then return true end
    end
    return false
end
-- Camera region for visual previews only, NOT verified player tenancy.
function M.visualZone(x,z)
    if not(finite(x) and finite(z)) then return nil end
    for id,zone in pairs(M.Zones) do if inBounds(zone.sea,x,z) then return id end end
    return nil
end
function M.arrival(zoneId)
    if zoneId=="starter" then return M.StarterArrival end
    local zone=M.Zones[zoneId]
    return if zone then zone.spawn else nil
end
-- Future integration owner must deliberately wire this and validate current
-- server-owned loadout/progression/zone, movement state, and empty flock.
function M.gateDecision(gateId,context)
    if not M.PortalsWired then return false,"not_integrated" end
    if type(context)~="table" or context.serverVerified~=true or context.emptyFlock~=true then
        return false,"unverified"
    end
    for _,gate in ipairs(M.Gates) do
        if gate.id==gateId then
            if context.zone~=gate.from or not(finite(context.x) and finite(context.z)) then return false,"wrong_zone" end
            if (context.x-gate.x)^2+(context.z-gate.z)^2>12^2 then return false,"too_far" end
            if gate.requiresEarnedUnlock and context.map2EarnedUnlock~=true then return false,"not_unlocked" end
            return true,gate.to
        end
    end
    return false,"unknown_gate"
end
-- Deterministic huge wave visuals. Long calm intervals and broad island side
-- shores (outside span/2) offer a future dodge path. No starter hazard edits.
function M.waveAt(zoneId,lane,t)
    local zone=M.Zones[zoneId]
    local route=zone and zone.routes[lane]
    if not route or type(t)~="number" or t~=t or t<0 or t>1e12 then return nil end
    local offset=(lane-1)*9
    if t<offset then return nil end
    local cycle=math.floor((t-offset)/M.WavePeriod)
    local phase=(t-offset)%M.WavePeriod
    local class=M.WaveClasses[(cycle+lane-1)%#M.WaveClasses+1]
    local front=route.start-phase*class.speed
    if front<route.finish then return nil end
    return {id=class.id,height=class.height,clearance=class.clearance,speed=class.speed,color=class.color,
        front=front,width=M.WaveBand,span=route.span,dx=route.dx,dz=route.dz,
        x=zone.x+route.dx*front,z=zone.z+route.dz*front,cycle=cycle}
end
return table.freeze(M)
