-- Pure decorative perimeter topology. No playable area, collision or authority.
-- A continuous curved rock belt fills the distant horizon, with staggered
-- heights, layered stone and grassy/wedged silhouettes rather than a flat box.
local B={}
B.Segments=24
B.Depth=22
B.Zones=table.freeze({
    table.freeze({id="starter",x=0,z=0,r=285,seed=1,
        sea={minX=-900,maxX=900,minZ=-900,maxZ=900},landRadius=111}),
    table.freeze({id="outer",x=0,z=1200,r=288,seed=3,
        sea={minX=-360,maxX=360,minZ=900,maxZ=1520},landRadius=257}),
    table.freeze({id="stormglass",x=1680,z=1200,r=290,seed=5,
        sea={minX=1280,maxX=2080,minZ=880,maxZ=1580},landRadius=243}),
})
local coastRock={"A5B4A6","B9B99A","9DB5B1","C3B69B","A9B6A6","B7BCA1"}
local coastBase={"7A9296","A6987D","779F9D"}
local coastGreen={"39C67F","6BD87A","37B99C","8DE180","47CDA3","6BCC71"}
local stormRock={"8D9BE2","9DA9EC","8094D9","B0A0E6","7E9DD9","A2AEE8"}
local stormBase={"536FAF","5969B2","6878C2"}
local stormGreen={"6AD4E0","7ED9E6","A8C3FF","8DD7F0","BCB4FF","86CBE6"}
function B.segment(zone,index)
    assert(type(index)=="number" and index%1==0 and index>=1 and index<=B.Segments)
    local a=2*math.pi*(index-1)/B.Segments
    local dx,dz=math.sin(a),-math.cos(a)
    local v=(index*7+zone.seed)%6+1
    local storm=zone.id=="stormglass"
    local width=2*(zone.r+B.Depth/2)*math.tan(math.pi/B.Segments)+1.5
    return {
        x=zone.x+dx*zone.r,z=zone.z+dz*zone.r,dx=dx,dz=dz,angle=a,
        width=width,depth=B.Depth,height=34+(v-1)*6,capHeight=5+(index+zone.seed)%5,
        rock=(if storm then stormRock else coastRock)[v],
        base=(if storm then stormBase else coastBase)[(index+zone.seed)%3+1],
        green=(if storm then stormGreen else coastGreen)[v],
        foliage=(index+zone.seed)%4==0,storm=storm,
    }
end
-- Exact x/z corners of the widest, deepest perimeter segment footprint.
function B.corners(s)
    local result={}
    for _,a in ipairs({-1,1}) do for _,b in ipairs({-1,1}) do
        table.insert(result,{x=s.x+s.dx*a*s.depth/2-s.dz*b*s.width/2,
            z=s.z+s.dz*a*s.depth/2+s.dx*b*s.width/2})
    end end
    return result
end
return table.freeze(B)
