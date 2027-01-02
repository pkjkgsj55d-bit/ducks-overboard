local G=require("../src/shared/StarterWaveGeometry")
local C=require("../src/shared/Config")
local function near(a,b,e) assert(math.abs(a-b)<e,string.format("%s ~= %s",a,b)) end
assert(G.ShapeCount==51)
assert(G.Top>3 and G.Top<3.2)
assert(G.HalfSpan>=19 and G.HalfSpan<20)
assert(G.HalfDepth>=3.1 and G.HalfDepth<3.4)
local function point(lane,time,u,v,feet,r,h,front)
 local d=C.Lanes[lane]
 local wave=front or C.wave(time,lane)
 assert(wave)
 return {x=d.x*(wave+u)+d.z*v,z=d.z*(wave+u)-d.x*v,feetY=feet,time=time,bodyRadius=r,bodyHeight=h}
end
local function hit(lane,a,b)
 local hits,ok=G.sweep(C,a,b);assert(ok)
 for _,v in ipairs(hits) do if v.lane==lane then return v end end
 return nil
end
for lane=1,4 do
 local t=10+(lane-1)*3+2
 -- Static feet with the moving crest; same face match all directions.
 local a=point(lane,t,0,0,6)
 local b=point(lane,t+.1,0,0,6)
 assert(hit(lane,a,b).contact)
 a.feetY=10;b.feetY=10
 local v=hit(lane,a,b);assert(v.clear and not v.contact and v.sideClear)
 -- Outer low profile: no hit although foot height under center max.
 a=point(lane,t,-1.7,16,8.8,.1,5);b=point(lane,t+.1,-1.7,16,8.8,.1,5)
 v=hit(lane,a,b);assert(v and not v.contact and not v.clear,"edge profile falsely hit")
 -- Same height at center intersects actual solid lip, despite legacy threshold.
 a=point(lane,t,-1.7,0,8.8,.1,5);b=point(lane,t+.1,-1.7,0,8.8,.1,5)
 assert(hit(lane,a,b).contact)
 -- Neither endpoint intersects, but sweep through the complete crest.
 a=point(lane,t,-8,0,6);b=point(lane,t+.2,8,0,6)
 v=hit(lane,a,b);assert(v.contact and v.fullCrossing and v.entry>0 and v.exit<1)
 -- Endpoint low outside overlap, high throughout overlap is safe.
 a=point(lane,t,-12,0,6);b=point(lane,t+.2,1,0,14)
 v=hit(lane,a,b);assert(v and v.clear and not v.contact and v.entry>.5)
 -- Diagonal corner: independently overlapping x/z ranges not simultaneous.
 a=point(lane,t,-10,18,6);b=point(lane,t+.2,0,30,6)
 assert(hit(lane,a,b)==nil)
 -- Roots outside the wave but a real body side still contacts the visual lip.
 a=point(lane,t,0,19.5,6);b=point(lane,t+.1,0,19.5,6)
 v=hit(lane,a,b);assert(v and v.contact and not v.sideClear)
 -- Height entirely below core (e.g. submerged body) is not a hit.
 a=point(lane,t,0,0,-5,.5,2);b=point(lane,t+.1,0,0,-5,.5,2)
 v=hit(lane,a,b);assert(v and not v.contact and not v.clear)
 local spawn=10+(lane-1)*3
 a=point(lane,spawn-.1,0,0,6,nil,nil,115)
 b=point(lane,spawn+.1,0,0,6)
 v=hit(lane,a,b);assert(v and v.contact and v.phaseEdge);near(v.entry,.5,1e-6)
 a.feetY=12;b.feetY=12
 v=hit(lane,a,b);assert(v and v.clear and v.phaseEdge)
 local expire=spawn+(115-19)/C.WaveSpeed
 a=point(lane,expire-.1,0,0,6)
 b=point(lane,expire+.1,0,0,6,nil,nil,19)
 v=hit(lane,a,b);assert(v and v.contact and v.phaseEdge);near(v.exit,.5,1e-5)
 a.feetY=12;b.feetY=12
 v=hit(lane,a,b);assert(v and v.clear and v.phaseEdge)
end
local a=point(1,12,0,0,6);local b=point(1,12.4,0,0,6)
local _,ok=G.sweep(C,a,b);assert(not ok)
b=point(1,12.1,0,0,6);b.feetY=0/0;_,ok=G.sweep(C,a,b);assert(not ok)
print("PASS 4-lane fixed visual core 51 OBBs, actual low/high/edge/phase sweeps and no fictitious collision, top",G.Top,G.HalfSpan,G.HalfDepth)

-- Real published entitlement grades and exact rendered halfspan in advisory HUD.
local jump128=C.starterCue(128,16,1)
local jump145=C.starterCue(145,16,1)
local jump160=C.starterCue(160,16,1)
local saturated=C.starterCue(200,16,1)
assert(jump145>jump128 and jump160>jump145 and saturated==jump160)
local _,stationary=C.starterCue(58,0,1)
local _,running=C.starterCue(58,16,1)
assert(not stationary and running)
assert(C.contact(80,70,16,G.HalfSpan+.99,1)~=nil)
assert(C.contact(80,70,16,G.HalfSpan+1.01,1)==nil)
