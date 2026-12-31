-- Actual exported starter geometry, all 376 appended footprints and
-- static clearance. No movement/receipt is granted by this visual fixture.
VERBOSE=false
local C=assert(loadstring(SRC.Config))()
local L=require("./RescueCellLayout")
local M=require("./MapExpansionPolicy")
local all={}
for _,h in ipairs(HARBOR) do
    local size=Vector3.new(unpack(h[4]))
    local c=CFrame.fromMatrix(Vector3.new(h[5][1],h[5][2],h[5][3]),Vector3.new(h[5][4],h[5][7],h[5][10]),Vector3.new(h[5][5],h[5][8],h[5][11]),Vector3.new(h[5][6],h[5][9],h[5][12]))
    local hx=(math.abs(c.r[1])*size.X+math.abs(c.r[2])*size.Y+math.abs(c.r[3])*size.Z)/2
    local hy=(math.abs(c.r[4])*size.X+math.abs(c.r[5])*size.Y+math.abs(c.r[6])*size.Z)/2
    local hz=(math.abs(c.r[7])*size.X+math.abs(c.r[8])*size.Y+math.abs(c.r[9])*size.Z)/2
    table.insert(all,{name=h[2],c=c,inv=c:Inverse(),size=size,hx=hx,hy=hy,hz=hz,
        cylinder=h[8]=="Cylinder",visible=h[9]<1,support=h[10] and h[11]})
end
local function support(parts,x,z)
    for _,p in ipairs(parts) do
        local q=p.inv*CFrame.new(x,6,z)
        local size=p.size
        if p.cylinder then
            if math.abs(q.X)<=size.X/2+.01 and (q.Y/(size.Y/2))^2+(q.Z/(size.Z/2))^2<=1.0001 then return true end
        elseif math.abs(q.X)<=size.X/2+.01 and math.abs(q.Y)<=size.Y/2+.01 and math.abs(q.Z)<=size.Z/2+.01 then return true end
    end
    return false
end
local n=0
for i,s in ipairs(C.Spots) do
    if i<=C.LegacySpotCount then continue end
    assert(M.onWalkable("starter",s.x,s.z),"server policy rejects actual new site "..i)
    assert(not L.starterBank(s.x,s.z))
    local candidates={}
    for _,p in ipairs(all) do
        if math.abs(p.c.X-s.x)<p.hx+1.25 and math.abs(p.c.Z-s.z)<p.hz+1.25 then
            if p.support then table.insert(candidates,p) end
            assert(not p.visible or p.c.Y+p.hy<=6.2 or p.c.Y-p.hy>=8.8,
                "new site "..i.." visually intersects "..p.name)
        end
    end
    assert(support(candidates,s.x,s.z),"new site missing actual support "..i)
    for k=0,7 do
        local angle=k*math.pi/4
        assert(support(candidates,s.x+1.25*math.cos(angle),s.z+1.25*math.sin(angle)),
            "new site full duck footprint missing support "..i)
    end
    n+=1
end
assert(n==376)
print("PASS 376 new starter sites, actual generated solid deck + full radius1.25 footprint, no visual overlap, server walkable policy")
