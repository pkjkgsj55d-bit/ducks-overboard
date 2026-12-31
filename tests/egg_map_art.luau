local Art=require("../src/server/EggMapArt")
local function near(a,b) assert(math.abs(a-b)<1e-5) end
local function dist(a,b)
    return math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2+(a[3]-b[3])^2)
end
assert(#Art.plan("other")==0)
local harbor,rift=Art.plan("harbor"),Art.plan("rift")
assert(#harbor==26 and #rift==42)
for _,items in ipairs({harbor,rift}) do
    for _,p in ipairs(items) do
        assert(#p.color==6 and tonumber(p.color,16))
        if p.kind=="segment" then
            assert(dist(p.a,p.b)>.3 and dist(p.a,p.b)<.8)
            assert(p.width>=.07 and p.width<=.1)
            for _,v in ipairs({p.a,p.b}) do
                assert(math.abs(v[2])<1.8 and dist(v,{0,0,0})<2.1)
            end
        else
            assert(p.kind=="shard" and p.size[2]<=.68)
            assert(dist(p.at,{0,0,0})<2.1)
        end
    end
end
for i=1,17 do
    near(dist(harbor[i].b,harbor[i+1].a),0)
    near(dist(rift[i].b,rift[i+1].a),0)
    near(dist(rift[i+18].b,rift[i+19].a),0)
end
near(dist(harbor[18].b,harbor[1].a),0)
for i=1,4 do
    local a,b=harbor[18+i],harbor[22+i]
    near(a.at[1],-b.at[1])
    near(a.at[2],b.at[2])
    near(a.angle,-b.angle)
end
assert(rift[1].color~=rift[19].color)
assert(rift[1].name~=rift[19].name)
print("PASS original egg station art plan, palette, arcs, symmetry and bounded geometry (26+42 parts)")
